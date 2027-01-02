package com.mergemeadow.meadownotify;

import android.annotation.SuppressLint;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Build;
import android.util.Log;

import androidx.annotation.NonNull;
import androidx.core.app.NotificationCompat;
import androidx.core.app.NotificationManagerCompat;
import androidx.core.content.ContextCompat;
import androidx.work.Data;
import androidx.work.Worker;
import androidx.work.WorkerParameters;

/**
 * WorkManager job behind one of Pip's reminders: when its delay is over it posts the notification
 * (channel "Reminders", Pip's flower icon, tap opens the game). Nothing leaves the phone.
 */
public class ReminderWorker extends Worker {
    static final String KEY_TITLE = "title";
    static final String KEY_BODY = "body";
    static final String CHANNEL_ID = "mm_reminders";
    static final String CHANNEL_NAME = "Reminders";
    static final String CHANNEL_DESCRIPTION = "A gentle note from Pip, at most once a day";
    /** One notification slot: a new reminder replaces the one still on screen. */
    static final String NOTIFICATION_TAG = "mm_reminder";
    static final int NOTIFICATION_ID = 7301;
    /** Merge Meadow mint (UiPopups.MINT darkened for contrast in the status bar). */
    static final int ACCENT = 0xFF5FB894;

    public ReminderWorker(@NonNull Context context, @NonNull WorkerParameters params) {
        super(context, params);
    }

    @NonNull
    @Override
    public Result doWork() {
        Data data = getInputData();
        post(getApplicationContext(), data.getString(KEY_TITLE), data.getString(KEY_BODY));
        // Never retried: a reminder that could not be shown is simply skipped.
        return Result.success();
    }

    /** Android lets the game post notifications (13+: permission; every version: not switched off). */
    static boolean allowed(Context c) {
        if (Build.VERSION.SDK_INT >= 33
                && ContextCompat.checkSelfPermission(c, MeadowNotifyPlugin.PERMISSION) != PackageManager.PERMISSION_GRANTED) {
            return false;
        }
        return NotificationManagerCompat.from(c).areNotificationsEnabled();
    }

    @SuppressLint("MissingPermission")
    static void post(Context c, String title, String body) {
        if (title == null || title.isEmpty() || !allowed(c)) {
            return;
        }
        try {
            ensureChannel(c);
            NotificationCompat.Builder builder = new NotificationCompat.Builder(c, CHANNEL_ID)
                    .setSmallIcon(R.drawable.mm_notify_icon)
                    .setColor(ACCENT)
                    .setContentTitle(title)
                    .setContentText(body == null ? "" : body)
                    .setStyle(new NotificationCompat.BigTextStyle().bigText(body == null ? "" : body))
                    .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                    .setCategory(NotificationCompat.CATEGORY_REMINDER)
                    .setAutoCancel(true);
            PendingIntent open = openGame(c);
            if (open != null) {
                builder.setContentIntent(open);
            }
            NotificationManagerCompat.from(c).notify(NOTIFICATION_TAG, NOTIFICATION_ID, builder.build());
        } catch (Throwable t) {
            Log.w(MeadowNotifyPlugin.TAG, "post failed: " + MeadowNotifyPlugin.describe(t));
        }
    }

    /** Removes Pip's notification if it is still on screen (the player opened the game). */
    static void dismiss(Context c) {
        try {
            NotificationManagerCompat.from(c).cancel(NOTIFICATION_TAG, NOTIFICATION_ID);
        } catch (Throwable t) {
            Log.w(MeadowNotifyPlugin.TAG, "dismiss failed: " + MeadowNotifyPlugin.describe(t));
        }
    }

    private static void ensureChannel(Context c) {
        if (Build.VERSION.SDK_INT < 26) {
            return;
        }
        NotificationManager manager = c.getSystemService(NotificationManager.class);
        if (manager == null || manager.getNotificationChannel(CHANNEL_ID) != null) {
            return;
        }
        NotificationChannel channel = new NotificationChannel(CHANNEL_ID, CHANNEL_NAME,
                NotificationManager.IMPORTANCE_DEFAULT);
        channel.setDescription(CHANNEL_DESCRIPTION);
        manager.createNotificationChannel(channel);
    }

    private static PendingIntent openGame(Context c) {
        Intent launch = c.getPackageManager().getLaunchIntentForPackage(c.getPackageName());
        if (launch == null) {
            return null;
        }
        launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED);
        int flags = PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE;
        return PendingIntent.getActivity(c, NOTIFICATION_ID, launch, flags);
    }
}
