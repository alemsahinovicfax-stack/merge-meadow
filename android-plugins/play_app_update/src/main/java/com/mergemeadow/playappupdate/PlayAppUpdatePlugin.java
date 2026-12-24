package com.mergemeadow.playappupdate;

import android.app.Activity;
import android.content.Intent;
import android.util.Log;

import com.google.android.play.core.appupdate.AppUpdateInfo;
import com.google.android.play.core.appupdate.AppUpdateManager;
import com.google.android.play.core.appupdate.AppUpdateManagerFactory;
import com.google.android.play.core.appupdate.AppUpdateOptions;
import com.google.android.play.core.install.InstallException;
import com.google.android.play.core.install.model.ActivityResult;
import com.google.android.play.core.install.model.AppUpdateType;
import com.google.android.play.core.install.model.UpdateAvailability;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.HashSet;
import java.util.Set;

/**
 * Merge Meadow: Google Play In-App Updates (immediate flow) for Godot 4 (Android plugin v2).
 *
 * GDScript: Engine.get_singleton("PlayAppUpdate")
 *   check_update()            -> update_checked(availability, immediate_allowed, staleness_days,
 *                                                available_version_code, install_status)
 *                                or update_check_failed(error_code, message)
 *   start_immediate_update()  -> update_flow_result(result, activity_result_code)
 *
 * The policy (when to ask, when to block) lives in GDScript (scripts/autoload/app_update.gd).
 * This class only talks to Play. Every failure is reported, never thrown: a sideloaded build,
 * a phone without Play or no internet must leave the game playable.
 */
public class PlayAppUpdatePlugin extends GodotPlugin {
    private static final String TAG = "PlayAppUpdate";

    /** Request code for the Play update activity (fits in 16 bits). */
    static final int REQUEST_CODE = 23571;

    /** update_flow_result: the player accepted (for IMMEDIATE Play usually restarts the app first). */
    public static final int FLOW_OK = 0;
    /** update_flow_result: the player closed the Play update screen. */
    public static final int FLOW_CANCELED = 1;
    /** update_flow_result: Play reported an error (RESULT_IN_APP_UPDATE_FAILED or an exception). */
    public static final int FLOW_FAILED = 2;
    /** update_flow_result: nothing to start (no update, IMMEDIATE not allowed, no activity). */
    public static final int FLOW_NOT_STARTED = 3;

    /** staleness_days when Play does not know it (null in the API). */
    static final int STALENESS_UNKNOWN = -1;
    /** error_code when the failure is not an InstallException. */
    static final int ERROR_OTHER = -1;

    private static final SignalInfo SIG_CHECKED = new SignalInfo("update_checked",
            Integer.class, Boolean.class, Integer.class, Integer.class, Integer.class);
    private static final SignalInfo SIG_CHECK_FAILED = new SignalInfo("update_check_failed",
            Integer.class, String.class);
    private static final SignalInfo SIG_FLOW_RESULT = new SignalInfo("update_flow_result",
            Integer.class, Integer.class);

    private AppUpdateManager manager;

    public PlayAppUpdatePlugin(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "PlayAppUpdate";
    }

    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> signals = new HashSet<>();
        signals.add(SIG_CHECKED);
        signals.add(SIG_CHECK_FAILED);
        signals.add(SIG_FLOW_RESULT);
        return signals;
    }

    /** Asks Play whether a newer version exists. Answers with update_checked or update_check_failed. */
    @UsedByGodot
    public void check_update() {
        runOnUiThread(() -> {
            try {
                AppUpdateManager m = manager();
                if (m == null) {
                    emitCheckFailed(ERROR_OTHER, "no activity");
                    return;
                }
                m.getAppUpdateInfo()
                        .addOnSuccessListener(this::emitChecked)
                        .addOnFailureListener(e -> emitCheckFailed(errorCode(e), describe(e)));
            } catch (Throwable t) {
                emitCheckFailed(ERROR_OTHER, describe(t));
            }
        });
    }

    /**
     * Opens Play's full-screen update screen (IMMEDIATE). Fetches a fresh AppUpdateInfo first,
     * because one AppUpdateInfo can start a flow only once. Also resumes an update that is
     * already in progress (DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS). Answers with update_flow_result.
     */
    @UsedByGodot
    public void start_immediate_update() {
        runOnUiThread(() -> {
            try {
                AppUpdateManager m = manager();
                if (m == null) {
                    emitFlow(FLOW_NOT_STARTED, 0);
                    return;
                }
                m.getAppUpdateInfo()
                        .addOnSuccessListener(info -> startFlow(m, info))
                        .addOnFailureListener(e -> {
                            Log.w(TAG, "update info for the flow failed: " + describe(e));
                            emitFlow(FLOW_FAILED, errorCode(e));
                        });
            } catch (Throwable t) {
                Log.w(TAG, "start_immediate_update failed: " + describe(t));
                emitFlow(FLOW_FAILED, ERROR_OTHER);
            }
        });
    }

    @Override
    public void onMainActivityResult(int requestCode, int resultCode, Intent data) {
        super.onMainActivityResult(requestCode, resultCode, data);
        if (requestCode != REQUEST_CODE) {
            return;
        }
        int result;
        if (resultCode == Activity.RESULT_OK) {
            result = FLOW_OK;
        } else if (resultCode == Activity.RESULT_CANCELED) {
            result = FLOW_CANCELED;
        } else {
            // ActivityResult.RESULT_IN_APP_UPDATE_FAILED or anything unknown.
            result = FLOW_FAILED;
        }
        if (resultCode == ActivityResult.RESULT_IN_APP_UPDATE_FAILED) {
            Log.w(TAG, "Play reported RESULT_IN_APP_UPDATE_FAILED");
        }
        emitFlow(result, resultCode);
    }

    private void startFlow(AppUpdateManager m, AppUpdateInfo info) {
        try {
            int availability = info.updateAvailability();
            boolean inProgress = availability == UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS;
            boolean allowed = availability == UpdateAvailability.UPDATE_AVAILABLE
                    && info.isUpdateTypeAllowed(AppUpdateType.IMMEDIATE);
            Activity activity = getActivity();
            if (activity == null || !(inProgress || allowed)) {
                emitFlow(FLOW_NOT_STARTED, 0);
                return;
            }
            boolean started = m.startUpdateFlowForResult(info, activity,
                    AppUpdateOptions.newBuilder(AppUpdateType.IMMEDIATE).build(), REQUEST_CODE);
            if (!started) {
                emitFlow(FLOW_NOT_STARTED, 0);
            }
            // Started: the answer comes in onMainActivityResult (or Play restarts the app).
        } catch (Throwable t) {
            Log.w(TAG, "startUpdateFlowForResult failed: " + describe(t));
            emitFlow(FLOW_FAILED, ERROR_OTHER);
        }
    }

    private AppUpdateManager manager() {
        if (manager == null) {
            Activity activity = getActivity();
            if (activity == null) {
                return null;
            }
            manager = AppUpdateManagerFactory.create(activity.getApplicationContext());
        }
        return manager;
    }

    private void emitChecked(AppUpdateInfo info) {
        Integer staleness = info.clientVersionStalenessDays();
        final int availability = info.updateAvailability();
        final boolean immediate = info.isUpdateTypeAllowed(AppUpdateType.IMMEDIATE);
        final int days = staleness == null ? STALENESS_UNKNOWN : staleness;
        final int versionCode = info.availableVersionCode();
        final int installStatus = info.installStatus();
        runOnRenderThread(() -> emitSignal(SIG_CHECKED, availability, immediate, days, versionCode, installStatus));
    }

    private void emitCheckFailed(int code, String message) {
        Log.i(TAG, "check failed (" + code + "): " + message);
        runOnRenderThread(() -> emitSignal(SIG_CHECK_FAILED, code, message));
    }

    private void emitFlow(int result, int resultCode) {
        runOnRenderThread(() -> emitSignal(SIG_FLOW_RESULT, result, resultCode));
    }

    private static int errorCode(Throwable t) {
        if (t instanceof InstallException) {
            return ((InstallException) t).getErrorCode();
        }
        return ERROR_OTHER;
    }

    private static String describe(Throwable t) {
        String message = t.getMessage();
        return t.getClass().getSimpleName() + (message == null ? "" : ": " + message);
    }
}
