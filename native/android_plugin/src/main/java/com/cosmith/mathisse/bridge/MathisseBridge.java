package com.cosmith.mathisse.bridge;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.util.Log;
import android.webkit.WebView;
import android.webkit.WebViewClient;

import androidx.annotation.NonNull;
import androidx.core.content.FileProvider;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.SignalInfo;
import org.godotengine.godot.plugin.UsedByGodot;

import java.io.File;
import java.io.FileOutputStream;
import java.nio.charset.StandardCharsets;
import java.util.HashSet;
import java.util.Set;

/**
 * Android services for the Godot app.
 *
 * - readLegacyStorage(): the previous version of Mathisse was a web app in a WebView (Capacitor),
 *   served from https://localhost. Its data (profiles, progress...) is still in that WebView's
 *   localStorage, in this app's data folder: the new app installs over the old one with the same
 *   package name and key. A hidden WebView with the same origin reads it back and hands every
 *   "mathisse:" key to Godot, as JSON, with the "legacy_storage" signal ("null" when nothing).
 * - shareText(): share a file (save code, progress export) with the Android share sheet, through
 *   the FileProvider that Godot already declares (authority <package>.fileprovider, files dir).
 */
public class MathisseBridge extends GodotPlugin {
    private static final String TAG = "MathisseBridge";
    private static final String ORIGIN = "https://localhost/";
    private static final String DUMP =
            "(function(){try{var o={};for(var i=0;i<localStorage.length;i++){var k=localStorage.key(i);"
            + "if(k&&k.indexOf('mathisse:')===0)o[k]=localStorage.getItem(k);}return JSON.stringify(o);}"
            + "catch(e){return 'error:'+e;}})()";

    private WebView webView;

    public MathisseBridge(Godot godot) {
        super(godot);
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "MathisseBridge";
    }

    @NonNull
    @Override
    public Set<SignalInfo> getPluginSignals() {
        Set<SignalInfo> s = new HashSet<>();
        s.add(new SignalInfo("legacy_storage", String.class));
        return s;
    }

    @UsedByGodot
    public void readLegacyStorage() {
        final Activity activity = getActivity();
        if (activity == null) {
            emitSignal("legacy_storage", "null");
            return;
        }
        activity.runOnUiThread(() -> {
            try {
                webView = new WebView(activity);
                webView.getSettings().setJavaScriptEnabled(true);
                webView.getSettings().setDomStorageEnabled(true);
                webView.setWebViewClient(new WebViewClient() {
                    private boolean done = false;

                    @Override
                    public void onPageFinished(WebView view, String url) {
                        if (done) return;
                        done = true;
                        view.evaluateJavascript(DUMP, value -> {
                            // value is the JSON encoding of the returned string.
                            emitSignal("legacy_storage", value == null ? "null" : value);
                            view.destroy();
                            webView = null;
                        });
                    }
                });
                webView.loadDataWithBaseURL(ORIGIN, "<!DOCTYPE html><html><body></body></html>", "text/html", "utf-8", null);
            } catch (Throwable t) {
                Log.w(TAG, "readLegacyStorage", t);
                emitSignal("legacy_storage", "null");
            }
        });
    }

    @UsedByGodot
    public boolean shareText(String title, String fileName, String text) {
        Activity activity = getActivity();
        if (activity == null) return false;
        try {
            File dir = new File(activity.getFilesDir(), "share");
            //noinspection ResultOfMethodCallIgnored
            dir.mkdirs();
            File f = new File(dir, fileName);
            try (FileOutputStream out = new FileOutputStream(f)) {
                out.write(text.getBytes(StandardCharsets.UTF_8));
            }
            Uri uri = FileProvider.getUriForFile(activity, activity.getPackageName() + ".fileprovider", f);
            Intent send = new Intent(Intent.ACTION_SEND);
            send.setType(fileName.endsWith(".json") ? "application/json" : "text/plain");
            send.putExtra(Intent.EXTRA_STREAM, uri);
            send.putExtra(Intent.EXTRA_SUBJECT, title);
            send.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
            Intent chooser = Intent.createChooser(send, title);
            chooser.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
            activity.runOnUiThread(() -> activity.startActivity(chooser));
            return true;
        } catch (Throwable t) {
            Log.w(TAG, "shareText", t);
            return false;
        }
    }
}
