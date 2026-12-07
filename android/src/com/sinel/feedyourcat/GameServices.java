package com.sinel.feedyourcat;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.util.Log;

import com.google.android.gms.games.PlayGames;
import com.google.android.gms.games.PlayGamesSdk;
import com.google.android.gms.tasks.Task;

// Play Games Services v2 for gameservices.cpp. Leaderboards and achievements
// come by their keys from the design sheet; their Play Console ids are the
// gs_<key> strings in res/values/game_services.xml. While gs_app_id is empty
// the service stays unavailable and every call is ignored.
public class GameServices {
    private static final String TAG = "GameServices";
    private static final int RC_UI = 9001;
    private static boolean available = false;

    private static native void onAvailable(boolean available);
    private static native void onSignInResult(boolean signedIn, String playerName, String playerId);

    public static void init(Context context) {
        final Activity activity = (Activity) context;
        if (string(activity, "gs_app_id") == null) {
            Log.i(TAG, "gs_app_id is not set, game services are off");
            onAvailable(false);
            return;
        }
        activity.runOnUiThread(() -> {
            PlayGamesSdk.initialize(activity);
            available = true;
            onAvailable(true);
            // v2 signs in automatically at start when it can
            checkAuth(activity);
        });
    }

    // Asks again who is signed in, e.g. when the game comes back to the
    // foreground after the player changed the account of the game in the Play
    // Games settings (v2 has no sign-out or account switch in the game)
    public static void refresh(Context context) {
        final Activity activity = (Activity) context;
        if (!available)
            return;
        activity.runOnUiThread(() -> checkAuth(activity));
    }

    private static void checkAuth(Activity activity) {
        PlayGames.getGamesSignInClient(activity).isAuthenticated().addOnCompleteListener(
                task -> handleAuth(activity, task.isSuccessful() && task.getResult().isAuthenticated()));
    }

    public static void signIn(Context context) {
        final Activity activity = (Activity) context;
        if (!available)
            return;
        activity.runOnUiThread(() ->
            PlayGames.getGamesSignInClient(activity).signIn().addOnCompleteListener(
                    task -> handleAuth(activity, task.isSuccessful() && task.getResult().isAuthenticated())));
    }

    public static void submitScore(Context context, String key, long score) {
        final Activity activity = (Activity) context;
        final String id = id(activity, key);
        if (id == null)
            return;
        activity.runOnUiThread(() -> PlayGames.getLeaderboardsClient(activity).submitScore(id, score));
    }

    public static void unlock(Context context, String key) {
        final Activity activity = (Activity) context;
        final String id = id(activity, key);
        if (id == null)
            return;
        activity.runOnUiThread(() -> PlayGames.getAchievementsClient(activity).unlock(id));
    }

    // current and total are in the steps set in Play Console; setSteps never
    // lowers the progress, so sending the same value again is harmless
    public static void setProgress(Context context, String key, int current, int total) {
        final Activity activity = (Activity) context;
        final String id = id(activity, key);
        if (id == null || current <= 0)
            return;
        final int steps = Math.min(current, total);
        activity.runOnUiThread(() -> PlayGames.getAchievementsClient(activity).setSteps(id, steps));
    }

    public static void showLeaderboard(Context context, String key) {
        final Activity activity = (Activity) context;
        if (!available)
            return;
        final String id = key.isEmpty() ? null : id(activity, key);
        if (!key.isEmpty() && id == null)
            return;
        activity.runOnUiThread(() -> {
            Task<Intent> intent = id == null
                    ? PlayGames.getLeaderboardsClient(activity).getAllLeaderboardsIntent()
                    : PlayGames.getLeaderboardsClient(activity).getLeaderboardIntent(id);
            show(activity, intent);
        });
    }

    public static void showAchievements(Context context) {
        final Activity activity = (Activity) context;
        if (!available)
            return;
        activity.runOnUiThread(() ->
            show(activity, PlayGames.getAchievementsClient(activity).getAchievementsIntent()));
    }

    @SuppressWarnings("deprecation")
    private static void show(Activity activity, Task<Intent> intent) {
        intent.addOnSuccessListener(i -> activity.startActivityForResult(i, RC_UI))
              .addOnFailureListener(e -> Log.w(TAG, "cannot show the game services UI", e));
    }

    private static void handleAuth(Activity activity, boolean signedIn) {
        if (!signedIn) {
            onSignInResult(false, "", "");
            return;
        }
        // the player id keeps each player's progress apart on a shared device
        PlayGames.getPlayersClient(activity).getCurrentPlayer().addOnCompleteListener(task -> {
            if (task.isSuccessful())
                onSignInResult(true, task.getResult().getDisplayName(), task.getResult().getPlayerId());
            else
                onSignInResult(false, "", "");
        });
    }

    private static String id(Activity activity, String key) {
        return available ? string(activity, "gs_" + key) : null;
    }

    @SuppressWarnings("DiscouragedApi")
    private static String string(Activity activity, String name) {
        int res = activity.getResources().getIdentifier(name, "string", activity.getPackageName());
        if (res == 0)
            return null;
        String value = activity.getString(res);
        return value.isEmpty() ? null : value;
    }
}
