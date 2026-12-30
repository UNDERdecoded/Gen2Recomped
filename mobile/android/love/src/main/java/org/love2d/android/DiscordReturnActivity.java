package org.love2d.android;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.util.Log;

import java.io.File;
import java.io.FileOutputStream;

/**
 * The way back from Discord's sign-in page (coordfix dlink).
 *
 * The direct sign-in used to send the browser to http://127.0.0.1, where the
 * game listens. With the browser in front Android may freeze the game's whole
 * process, threads included: "this site can't be reached". Discord therefore
 * opens the link discord-<application id>:/authorize/callback instead, which
 * the manifest gives to this activity. It shows nothing: it leaves the reply
 * (?code=...&state=...) in the app's private storage for
 * src/online/discord/Auth.lua and brings the game back to the front.
 *
 * Any app may open such a link, so nothing here is trusted: Lua compares the
 * state with the one of the sign-in it started, and the code is worthless
 * without that sign-in's verifier (PKCE). The reply is never logged.
 */
public class DiscordReturnActivity extends Activity {
    private static final int MAX = 2048;

    /** Where the reply waits; GameActivity tells Lua through RR_DISCORD_RETURN. */
    static File replyFile(Context context) {
        return new File(context.getNoBackupFilesDir(), "discord_return.txt");
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        try {
            Uri link = getIntent() != null ? getIntent().getData() : null;
            String query = link != null ? link.getEncodedQuery() : null;
            if (query != null && query.length() > 0 && query.length() <= MAX) {
                File target = replyFile(this);
                File staged = new File(target.getPath() + ".part");
                FileOutputStream out = new FileOutputStream(staged);
                try {
                    out.write(query.getBytes("UTF-8"));
                } finally {
                    out.close();
                }
                target.delete();
                if (!staged.renameTo(target)) staged.delete();
            }
        } catch (Exception e) {
            Log.d("DiscordReturn", "could not keep the sign-in reply");
        }
        try {
            Intent game = getPackageManager().getLaunchIntentForPackage(getPackageName());
            if (game != null) startActivity(game);
        } catch (Exception e) {
            Log.d("DiscordReturn", "could not bring the game back");
        }
        finish();
    }
}
