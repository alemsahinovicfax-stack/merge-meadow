package com.mergemeadow.meadownotify;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;
import android.util.Log;

import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;
import androidx.work.Data;
import androidx.work.ExistingWorkPolicy;
import androidx.work.OneTimeWorkRequest;
import androidx.work.WorkManager;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.HashSet;
import java.util.Set;
import java.util.concurrent.TimeUnit;

/**
 * Merge Meadow: local reminders from Pip for Godot 4 (Android plugin v2, build 24 · G5).
 *
 * GDScript: Engine.get_singleton("MeadowNotify")
 *   are_enabled()                         -> bool: Android lets the game post notifications now
 *   needs_permission()                    -> bool: Android 13+ and POST_NOTIFICATIONS not granted
 *   request_permission()                  -> permission_result(granted)
 *   open_settings()                       opens Android's notification settings for the game
 *   schedule(id, delay_sec, title, body)  one reminder after delay_sec (WorkManager, survives reboot)
 *   cancel_all()                          drops every scheduled reminder and the one on screen
 *   show_now(title, body)                 posts one right away (manual test only)
 *
 * The rules (opt-in, when to ask, at most one a day, never on a day the player played) live in
 * GDScript (scripts/economy/reminder_policy.gd, scripts/autoload/reminders.gd). This class only
 * talks to Android. Every failure is logged, never thrown: the game must keep running.
 */
public class MeadowNotifyPlugin extends GodotPlugin {
    static final String TAG = "MeadowNotify";
    static final String PERMISSION = "android.permission.POST_NOTIFICATIONS";
    /** Request code for the permission dialog (fits in 16 bits, differs from PlayAppUpdate's 23571). */
    static final int REQUEST_CODE = 23572;
    /** Every reminder carries this WorkManager tag, so cancel_all reaches all of them. */
    static final String WORK_TAG = "mm_reminder";
    /** Unique work name per reminder id: scheduling the same id again replaces it. */
    static final String WORK_PREFIX = "mm_reminder_";

    private static final SignalInfo SIG_PERMISSION = new SignalInfo("permission_result", Boolean.class);

    public MeadowNotifyPlugin(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "MeadowNotify";
    }

    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> signals = new HashSet<>();
        signals.add(SIG_PERMISSION);
        return signals;
    }

    /** Android lets the game post notifications (permission on 13+ and not switched off by the player). */
    @UsedByGodot
    public boolean are_enabled() {
        Context c = context();
        return c != null && ReminderWorker.allowed(c);
    }

    /** Android 13+ and POST_NOTIFICATIONS not granted yet. */
    @UsedByGodot
    public boolean needs_permission() {
        Context c = context();
        return c != null && Build.VERSION.SDK_INT >= 33
                && ContextCompat.checkSelfPermission(c, PERMISSION) != PackageManager.PERMISSION_GRANTED;
    }

    /**
     * Shows Android's permission dialog (13+). Answers with permission_result(granted). Below 13,
     * or when already granted, answers at once with are_enabled(). After two refusals Android
     * answers "denied" without a dialog: the game then sends the player to open_settings().
     */
    @UsedByGodot
    public void request_permission() {
        runOnUiThread(() -> {
            try {
                Activity activity = getActivity();
                if (activity == null) {
                    emitPermission(false);
                    return;
                }
                if (!needs_permission()) {
                    emitPermission(are_enabled());
                    return;
                }
                ActivityCompat.requestPermissions(activity, new String[] {PERMISSION}, REQUEST_CODE);
            } catch (Throwable t) {
                Log.w(TAG, "request_permission failed: " + describe(t));
                emitPermission(false);
            }
        });
    }

    @Override
    public void onMainRequestPermissionsResult(int requestCode, String[] permissions, int[] grantResults) {
        super.onMainRequestPermissionsResult(requestCode, permissions, grantResults);
        if (requestCode != REQUEST_CODE) {
            return;
        }
        boolean granted = grantResults != null && grantResults.length > 0
                && grantResults[0] == PackageManager.PERMISSION_GRANTED;
        emitPermission(granted && are_enabled());
    }

    /** Android's notification settings for this game (the player turns reminders on there after a refusal). */
    @UsedByGodot
    public void open_settings() {
        runOnUiThread(() -> {
            Activity activity = getActivity();
            if (activity == null) {
                return;
            }
            try {
                Intent intent;
                if (Build.VERSION.SDK_INT >= 26) {
                    intent = new Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS);
                    intent.putExtra(Settings.EXTRA_APP_PACKAGE, activity.getPackageName());
                } else {
                    intent = new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.fromParts("package", activity.getPackageName(), null));
                }
                activity.startActivity(intent);
            } catch (Throwable t) {
                Log.w(TAG, "open_settings failed: " + describe(t));
            }
        });
    }

    /** One reminder after delaySec seconds. The same id again replaces the earlier one. */
    @UsedByGodot
    public void schedule(int id, int delaySec, String title, String body) {
        Context c = context();
        if (c == null) {
            return;
        }
        try {
            Data data = new Data.Builder()
                    .putString(ReminderWorker.KEY_TITLE, title)
                    .putString(ReminderWorker.KEY_BODY, body)
                    .build();
            OneTimeWorkRequest request = new OneTimeWorkRequest.Builder(ReminderWorker.class)
                    .setInitialDelay(Math.max(0, delaySec), TimeUnit.SECONDS)
                    .setInputData(data)
                    .addTag(WORK_TAG)
                    .build();
            WorkManager.getInstance(c).enqueueUniqueWork(WORK_PREFIX + id, ExistingWorkPolicy.REPLACE, request);
        } catch (Throwable t) {
            Log.w(TAG, "schedule failed: " + describe(t));
        }
    }

    /** Drops every scheduled reminder and Pip's notification if it is on screen. */
    @UsedByGodot
    public void cancel_all() {
        Context c = context();
        if (c == null) {
            return;
        }
        try {
            WorkManager.getInstance(c).cancelAllWorkByTag(WORK_TAG);
        } catch (Throwable t) {
            Log.w(TAG, "cancel_all (work) failed: " + describe(t));
        }
        ReminderWorker.dismiss(c);
    }

    /** Posts a reminder right away. Only for testing on a phone or emulator. */
    @UsedByGodot
    public void show_now(String title, String body) {
        Context c = context();
        if (c != null) {
            ReminderWorker.post(c, title, body);
        }
    }

    private Context context() {
        Activity activity = getActivity();
        return activity == null ? null : activity.getApplicationContext();
    }

    private void emitPermission(boolean granted) {
        runOnRenderThread(() -> emitSignal(SIG_PERMISSION, granted));
    }

    static String describe(Throwable t) {
        String message = t.getMessage();
        return t.getClass().getSimpleName() + (message == null ? "" : ": " + message);
    }
}
