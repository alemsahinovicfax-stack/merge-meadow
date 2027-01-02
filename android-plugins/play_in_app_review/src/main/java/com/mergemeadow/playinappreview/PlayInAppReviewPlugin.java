package com.mergemeadow.playinappreview;

import android.app.Activity;
import android.util.Log;

import com.google.android.play.core.review.ReviewException;
import com.google.android.play.core.review.ReviewInfo;
import com.google.android.play.core.review.ReviewManager;
import com.google.android.play.core.review.ReviewManagerFactory;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.HashSet;
import java.util.Set;

/**
 * Merge Meadow: Google Play In-App Review for Godot 4 (Android plugin v2).
 *
 * GDScript: Engine.get_singleton("PlayInAppReview")
 *   request_review()  -> review_flow_finished(result, error_code, message)
 *
 * request_review() asks Play for a ReviewInfo (requestReviewFlow) and, when it gets one, opens
 * the review card over the game (launchReviewFlow). Play decides on its own whether the card is
 * really shown (quota) and never says whether the player rated, so RESULT_DONE only means "the
 * flow ended". The policy (when to ask) lives in GDScript (scripts/autoload/in_app_review.gd).
 * Every failure is reported, never thrown: a sideloaded build, a phone without Play or no
 * internet must leave the game playable.
 */
public class PlayInAppReviewPlugin extends GodotPlugin {
    private static final String TAG = "PlayInAppReview";

    /** review_flow_finished: the flow ended (the card may or may not have been shown). */
    public static final int RESULT_DONE = 0;
    /** review_flow_finished: requestReviewFlow failed (no Play, no network, not from Play...). */
    public static final int RESULT_REQUEST_FAILED = 1;
    /** review_flow_finished: launchReviewFlow failed. */
    public static final int RESULT_LAUNCH_FAILED = 2;
    /** review_flow_finished: nothing started (no activity, or a flow is already running). */
    public static final int RESULT_NOT_STARTED = 3;

    /** error_code when the failure is not a ReviewException. */
    static final int ERROR_OTHER = -1;

    private static final SignalInfo SIG_FINISHED = new SignalInfo("review_flow_finished",
            Integer.class, Integer.class, String.class);

    private ReviewManager manager;
    /** One flow at a time (only touched on the UI thread). */
    private boolean busy;

    public PlayInAppReviewPlugin(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "PlayInAppReview";
    }

    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> signals = new HashSet<>();
        signals.add(SIG_FINISHED);
        return signals;
    }

    /** Asks Play for a review card and opens it. Answers with review_flow_finished. */
    @UsedByGodot
    public void request_review() {
        runOnUiThread(() -> {
            if (busy) {
                emitFinished(RESULT_NOT_STARTED, 0, "busy");
                return;
            }
            try {
                ReviewManager m = manager();
                if (m == null) {
                    emitFinished(RESULT_NOT_STARTED, ERROR_OTHER, "no activity");
                    return;
                }
                busy = true;
                m.requestReviewFlow().addOnCompleteListener(task -> {
                    if (!task.isSuccessful()) {
                        busy = false;
                        Exception e = task.getException();
                        emitFinished(RESULT_REQUEST_FAILED, errorCode(e), describe(e));
                        return;
                    }
                    launch(m, task.getResult());
                });
            } catch (Throwable t) {
                busy = false;
                emitFinished(RESULT_REQUEST_FAILED, ERROR_OTHER, describe(t));
            }
        });
    }

    private void launch(ReviewManager m, ReviewInfo info) {
        try {
            Activity activity = getActivity();
            if (activity == null || info == null) {
                busy = false;
                emitFinished(RESULT_NOT_STARTED, ERROR_OTHER, "no activity");
                return;
            }
            m.launchReviewFlow(activity, info).addOnCompleteListener(flow -> {
                busy = false;
                if (flow.isSuccessful()) {
                    emitFinished(RESULT_DONE, 0, "");
                } else {
                    Exception e = flow.getException();
                    emitFinished(RESULT_LAUNCH_FAILED, errorCode(e), describe(e));
                }
            });
        } catch (Throwable t) {
            busy = false;
            emitFinished(RESULT_LAUNCH_FAILED, ERROR_OTHER, describe(t));
        }
    }

    private ReviewManager manager() {
        if (manager == null) {
            Activity activity = getActivity();
            if (activity == null) {
                return null;
            }
            manager = ReviewManagerFactory.create(activity.getApplicationContext());
        }
        return manager;
    }

    private void emitFinished(int result, int code, String message) {
        if (result != RESULT_DONE) {
            Log.i(TAG, "review flow result " + result + " (" + code + "): " + message);
        }
        final String text = message == null ? "" : message;
        runOnRenderThread(() -> emitSignal(SIG_FINISHED, result, code, text));
    }

    private static int errorCode(Throwable t) {
        if (t instanceof ReviewException) {
            return ((ReviewException) t).getErrorCode();
        }
        return ERROR_OTHER;
    }

    private static String describe(Throwable t) {
        if (t == null) {
            return "unknown";
        }
        String message = t.getMessage();
        return t.getClass().getSimpleName() + (message == null ? "" : ": " + message);
    }
}
