package app.fichoard;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.app.AlertDialog;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Color;
import android.graphics.Insets;
import android.graphics.Typeface;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.text.InputType;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.WindowInsets;
import android.view.inputmethod.EditorInfo;
import android.webkit.JavascriptInterface;
import android.webkit.JsPromptResult;
import android.webkit.JsResult;
import android.webkit.RenderProcessGoneDetail;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceError;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Button;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;

/**
 * Fic Hoard for Android: the web app of the reader's own server, in its own window.
 *
 * What the app adds to the web app: it remembers which server to open, it is a
 * "Share" target (sharing a story page from a browser adds the story), and story
 * links open in the app's own reader (ReaderActivity), which keeps the reader's
 * place as they read. Every other link opens in the device's browser.
 *
 * The app talks only to the server the reader entered, and to the story sites
 * the reader opens. Signing in happens in the web app. The web app tells the app
 * its session so the reader can report progress; it is kept in this app's
 * private storage, which is not part of device backups.
 */
public class MainActivity extends Activity {
    static final String PREFS = "fichoard";
    static final String KEY_SERVER = "server";
    /** The web app's sign-in, for the reader to report progress with. */
    static final String KEY_SESSION = "session";
    private static final int BRAND = Color.rgb(0x2A, 0x1F, 0x45);
    private static final int PAPER = Color.rgb(0xFB, 0xF7, 0xEF);
    private static final int INK = Color.rgb(0x1F, 0x1A, 0x2E);
    private static final int MUTED = Color.rgb(0x5F, 0x59, 0x75);
    private static final int ACCENT = Color.rgb(0x23, 0x7A, 0x52);
    private static final int DANGER = Color.rgb(0xB3, 0x26, 0x1E);

    private FrameLayout root;
    private WebView web;
    private String server;
    /** Debug builds only: a sign-in handed to the app by a test, applied once the page is up. */
    private String pendingToken;
    /** The page being opened, for "Try again"; the front page once something has loaded. */
    private String opening;
    private boolean loadFailed;

    @Override
    protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        root = new FrameLayout(this);
        root.setBackgroundColor(BRAND);
        // Android 15 draws apps under the status and navigation bars: keep our content between them,
        // and above the keyboard.
        root.setOnApplyWindowInsetsListener((v, insets) -> {
            // The space is taken here, once. The insets are then used up, so that the page inside does not
            // leave the same room again (a web page sees them as its "safe area" on Android 15 and later).
            if (Build.VERSION.SDK_INT >= 30) {
                Insets bars = insets.getInsets(WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout() | WindowInsets.Type.ime());
                v.setPadding(bars.left, bars.top, bars.right, bars.bottom);
                return WindowInsets.CONSUMED;
            }
            v.setPadding(insets.getSystemWindowInsetLeft(), insets.getSystemWindowInsetTop(),
                    insets.getSystemWindowInsetRight(), insets.getSystemWindowInsetBottom());
            return insets.consumeSystemWindowInsets();
        });
        setContentView(root);

        server = getSharedPreferences(PREFS, MODE_PRIVATE).getString(KEY_SERVER, null);
        applyTestExtras(getIntent());
        // Rebuilt by the system, or reopened from the list of recent apps: what was shared the first
        // time is not shared again.
        boolean again = saved != null || (getIntent().getFlags() & Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) != 0;
        if (server == null) showSetup(null);
        else showApp(again ? server + "/" : startUrl(getIntent()));
    }

    @Override
    protected void onDestroy() {
        if (web != null) web.destroy();
        web = null;
        super.onDestroy();
    }

    /** Take the web view off the screen for good. (Not ended on the spot: this can be called from inside one of its own calls.) */
    private void dropWeb() {
        final WebView old = web;
        web = null;
        if (old == null) return;
        root.removeView(old);
        root.post(old::destroy);
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        applyTestExtras(intent);
        if (server == null) return;
        if (web == null || pendingToken != null) showApp(startUrl(intent));
        else if (Intent.ACTION_SEND.equals(intent.getAction())) web.loadUrl(startUrl(intent));
    }

    /** Debug builds accept a server and a sign-in from the launching intent, so a test can drive the app. */
    private void applyTestExtras(Intent intent) {
        if (!BuildConfig.DEBUG || intent == null) return;
        String s = intent.getStringExtra("server");
        if (s != null) saveServer(s);
        String t = intent.getStringExtra("token");
        if (t != null && t.matches("fh_[A-Za-z0-9_-]+")) pendingToken = t;
        // A test can also open the reader on a sample page, read as if it were a story site's.
        String read = intent.getStringExtra("read");
        if (read != null) {
            startActivity(new Intent(this, ReaderActivity.class).putExtra("url", read).putExtra(ReaderActivity.EXTRA_READ_AS, intent.getStringExtra(ReaderActivity.EXTRA_READ_AS)));
        }
    }

    /** Where to open: the page that adds a shared story, or the app's front page. */
    private String startUrl(Intent intent) {
        if (intent != null && Intent.ACTION_SEND.equals(intent.getAction())) {
            String text = intent.getStringExtra(Intent.EXTRA_TEXT);
            intent.removeExtra(Intent.EXTRA_TEXT); // used once
            if (text != null && !text.trim().isEmpty()) return server + "/share?text=" + Uri.encode(text);
        }
        return server + "/";
    }

    private void saveServer(String address) {
        boolean another = address == null || !address.equals(server);
        server = address;
        SharedPreferences.Editor e = getSharedPreferences(PREFS, MODE_PRIVATE).edit();
        if (address == null) e.remove(KEY_SERVER);
        else e.putString(KEY_SERVER, address);
        if (another) e.remove(KEY_SESSION); // a sign-in belongs to one server
        e.apply();
    }

    // --- choosing a server -------------------------------------------------------------

    /** "example.org/library" -> "https://example.org". Null when it cannot be an address. */
    static String normalise(String typed) {
        String t = typed == null ? "" : typed.trim();
        if (t.isEmpty()) return null;
        if (!t.matches("(?i)^https?://.*")) t = "https://" + t;
        Uri u = Uri.parse(t);
        if (u.getHost() == null || u.getHost().isEmpty()) return null;
        String scheme = u.getScheme() == null ? "https" : u.getScheme().toLowerCase();
        return scheme + "://" + u.getEncodedAuthority();
    }

    private void showSetup(String problem) {
        dropWeb();
        LinearLayout box = column();
        box.setBackgroundColor(PAPER);
        box.setGravity(Gravity.CENTER_HORIZONTAL);

        TextView title = text(getString(R.string.setup_title), 28, INK);
        title.setTypeface(Typeface.DEFAULT_BOLD);
        TextView about = text(getString(R.string.setup_text), 16, MUTED);

        TextView label = text(getString(R.string.setup_label), 14, INK);
        label.setTypeface(Typeface.DEFAULT_BOLD);
        EditText address = new EditText(this);
        address.setHint(R.string.setup_hint);
        address.setSingleLine();
        address.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_URI);
        address.setImeOptions(EditorInfo.IME_ACTION_GO);
        address.setTextColor(INK);
        address.setHintTextColor(MUTED);
        address.setTextSize(TypedValue.COMPLEX_UNIT_SP, 18);
        label.setLabelFor(View.generateViewId());
        address.setId(label.getLabelFor());

        Button connect = new Button(this);
        connect.setText(R.string.setup_connect);
        connect.setAllCaps(false);
        connect.setTextSize(TypedValue.COMPLEX_UNIT_SP, 17);
        connect.setTextColor(Color.WHITE);
        connect.setBackgroundColor(ACCENT);
        connect.setMinHeight(dp(52));

        TextView status = text(problem == null ? "" : problem, 15, DANGER);

        Runnable submit = () -> {
            String candidate = normalise(address.getText().toString());
            if (candidate == null) {
                status.setText(R.string.setup_empty);
                return;
            }
            connect.setEnabled(false);
            status.setTextColor(MUTED);
            status.setText(R.string.setup_checking);
            new Thread(() -> {
                boolean ok = isFicHoard(candidate);
                runOnUiThread(() -> {
                    if (isFinishing() || isDestroyed()) return;
                    if (ok) {
                        saveServer(candidate);
                        showApp(startUrl(getIntent()));
                    } else {
                        connect.setEnabled(true);
                        status.setTextColor(DANGER);
                        status.setText(R.string.setup_no_answer);
                    }
                });
            }).start();
        };
        connect.setOnClickListener(v -> submit.run());
        address.setOnEditorActionListener((v, action, event) -> {
            submit.run();
            return true;
        });

        box.addView(title, spaced(0));
        box.addView(about, spaced(8));
        box.addView(label, spaced(28));
        box.addView(address, spaced(4));
        box.addView(connect, spaced(16));
        box.addView(status, spaced(16));
        root.removeAllViews();
        root.addView(box, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
    }

    /** True when a Fic Hoard server answers at that address. */
    private static boolean isFicHoard(String address) {
        HttpURLConnection c = null;
        try {
            c = (HttpURLConnection) new URL(address + "/v1/health").openConnection();
            c.setConnectTimeout(10_000);
            c.setReadTimeout(10_000);
            c.setInstanceFollowRedirects(false);
            if (c.getResponseCode() != 200) return false;
            try (InputStream in = c.getInputStream(); ByteArrayOutputStream out = new ByteArrayOutputStream()) {
                byte[] buf = new byte[2048];
                for (int n; (n = in.read(buf)) > 0 && out.size() < 16_384; ) out.write(buf, 0, n);
                return new String(out.toByteArray(), StandardCharsets.UTF_8).replace(" ", "").contains("\"ok\":true");
            }
        } catch (Exception e) {
            return false;
        } finally {
            if (c != null) c.disconnect();
        }
    }

    // --- the web app -------------------------------------------------------------------

    @SuppressLint("SetJavaScriptEnabled")
    private void showApp(String url) {
        int has = webViewVersion();
        if (has > 0 && has < OLDEST_WEBVIEW) {
            opening = url;
            showOldWebView(has);
            return;
        }
        dropWeb();
        opening = url;
        loadFailed = false;
        web = new WebView(this);
        web.setBackgroundColor(PAPER);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);   // the web app is a script application, served by the reader's own server
        s.setDomStorageEnabled(true);   // where the web app keeps its sign-in
        s.setAllowFileAccess(false);
        s.setAllowContentAccess(false);
        s.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        // Only pages of the reader's server are ever shown in this view (everything else is handed to the
        // browser below), so only they can reach this small bridge.
        web.addJavascriptInterface(new AppBridge(), "FicHoardApp");
        web.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                Uri target = request.getUrl();
                if (sameServer(target)) return false;
                if (ReaderActivity.isStorySite(target)) startActivity(new Intent(MainActivity.this, ReaderActivity.class).setData(target));
                else openOutside(target);
                return true;
            }

            @Override
            public void onReceivedError(WebView view, WebResourceRequest request, WebResourceError error) {
                if (view != web || !request.isForMainFrame()) return;
                loadFailed = true;
                showOffline();
            }

            @Override
            public void onReceivedHttpError(WebView view, WebResourceRequest request, WebResourceResponse answer) {
                // The server is there but cannot serve the app (it is restarting, or what stands in front of it is alone).
                if (view != web || !request.isForMainFrame() || answer.getStatusCode() < 500) return;
                loadFailed = true;
                showOffline();
            }

            @Override
            public boolean onRenderProcessGone(WebView view, RenderProcessGoneDetail detail) {
                // The page's own process died (the system needed its memory): start the page again, not the app.
                if (view == web) showApp(server + "/");
                return true;
            }

            @Override
            public void onPageFinished(WebView view, String finished) {
                if (view != web || loadFailed) return;
                Uri at = Uri.parse(finished);
                if (!sameServer(at)) return;
                opening = server + "/"; // it arrived: what was being opened (something shared) is done with
                // A server that has moved from http to https: remember where it lives now.
                if ("https".equalsIgnoreCase(at.getScheme()) && server.startsWith("http://")) {
                    SharedPreferences prefs = getSharedPreferences(PREFS, MODE_PRIVATE);
                    String signedIn = prefs.getString(KEY_SESSION, null); // the page may already have said who is signed in
                    saveServer("https://" + at.getEncodedAuthority());
                    if (signedIn != null) prefs.edit().putString(KEY_SESSION, signedIn).apply();
                }
                if (pendingToken == null) return;
                String token = pendingToken;
                pendingToken = null;
                view.evaluateJavascript("localStorage.setItem('fichoard.token','" + token + "');location.replace('/');", null);
            }
        });
        // The web app asks before anything that loses something ("Unhoard this fic?"). A web view
        // shows no such question by itself, and answers "no" for the reader: without this, those
        // buttons did nothing in the app.
        web.setWebChromeClient(new WebChromeClient() {
            @Override
            public boolean onJsConfirm(WebView view, String url, String message, JsResult result) {
                new AlertDialog.Builder(MainActivity.this).setMessage(message)
                        .setPositiveButton(R.string.ask_yes, (d, w) -> result.confirm())
                        .setNegativeButton(R.string.ask_no, (d, w) -> result.cancel())
                        .setOnCancelListener(d -> result.cancel()).show();
                return true;
            }

            @Override
            public boolean onJsAlert(WebView view, String url, String message, JsResult result) {
                new AlertDialog.Builder(MainActivity.this).setMessage(message)
                        .setPositiveButton(R.string.ask_ok, (d, w) -> result.confirm())
                        .setOnCancelListener(d -> result.cancel()).show();
                return true;
            }

            @Override
            public boolean onJsPrompt(WebView view, String url, String message, String defaultValue, JsPromptResult result) {
                EditText answer = new EditText(MainActivity.this);
                // The one thing the web app asks to be typed this way is a password.
                answer.setInputType(InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD);
                answer.setContentDescription(message);
                FrameLayout box = new FrameLayout(MainActivity.this);
                int pad = (int) TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 20, getResources().getDisplayMetrics());
                box.setPadding(pad, 0, pad, 0);
                box.addView(answer);
                new AlertDialog.Builder(MainActivity.this).setMessage(message).setView(box)
                        .setPositiveButton(R.string.ask_yes, (d, w) -> result.confirm(answer.getText().toString()))
                        .setNegativeButton(R.string.ask_no, (d, w) -> result.cancel())
                        .setOnCancelListener(d -> result.cancel()).show();
                return true;
            }
        });
        root.removeAllViews();
        root.addView(web, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        web.loadUrl(url);
    }

    private boolean sameServer(Uri u) {
        Uri home = Uri.parse(server);
        if (u == null || u.getHost() == null || home.getHost() == null) return false;
        if (home.getScheme().equalsIgnoreCase(String.valueOf(u.getScheme()))) return home.getEncodedAuthority().equalsIgnoreCase(String.valueOf(u.getEncodedAuthority()));
        // An address typed as http that the server itself sends on to https is still the same server.
        return "http".equalsIgnoreCase(home.getScheme()) && "https".equalsIgnoreCase(u.getScheme()) && home.getHost().equalsIgnoreCase(u.getHost());
    }

    /** Links that are neither the server's nor a story site's open in the device's browser. */
    private void openOutside(Uri target) {
        try {
            startActivity(new Intent(Intent.ACTION_VIEW, target).addCategory(Intent.CATEGORY_BROWSABLE));
        } catch (ActivityNotFoundException e) {
            Toast.makeText(this, R.string.no_browser, Toast.LENGTH_LONG).show();
        }
    }

    /**
     * The oldest "Android System WebView" the web app runs in. Android 8 phones came with a much
     * older one, and in that the app is an empty page: better to say what to update.
     */
    static final int OLDEST_WEBVIEW = 105;

    /** The version of this phone's web view, or 0 when the phone does not say. */
    private static int webViewVersion() {
        try {
            android.content.pm.PackageInfo web = WebView.getCurrentWebViewPackage();
            return web == null ? 0 : Integer.parseInt(web.versionName.split("\\.")[0].trim());
        } catch (RuntimeException e) {
            return 0;
        }
    }

    private void showOldWebView(int version) {
        dropWeb();
        LinearLayout box = column();
        box.setBackgroundColor(PAPER);
        box.setGravity(Gravity.CENTER);
        TextView message = text(getString(R.string.old_webview_text, version, OLDEST_WEBVIEW), 17, INK);
        Button update = new Button(this);
        update.setText(R.string.old_webview_update);
        update.setAllCaps(false);
        update.setTextColor(Color.WHITE);
        update.setBackgroundColor(ACCENT);
        update.setMinHeight(dp(52));
        update.setOnClickListener(v -> {
            android.content.pm.PackageInfo web = WebView.getCurrentWebViewPackage();
            String id = web == null ? "com.google.android.webview" : web.packageName;
            try {
                startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=" + id)));
            } catch (ActivityNotFoundException e) {
                openOutside(Uri.parse("https://play.google.com/store/apps/details?id=" + id));
            }
        });
        Button retry = new Button(this);
        retry.setText(R.string.offline_retry);
        retry.setAllCaps(false);
        retry.setMinHeight(dp(52));
        retry.setOnClickListener(v -> showApp(opening != null ? opening : server + "/"));
        box.addView(message, spaced(0));
        box.addView(update, spaced(24));
        box.addView(retry, spaced(12));
        root.removeAllViews();
        root.addView(box, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
    }

    private void showOffline() {
        dropWeb();
        LinearLayout box = column();
        box.setBackgroundColor(PAPER);
        box.setGravity(Gravity.CENTER);
        TextView message = text(getString(R.string.offline_text, server), 17, INK);
        Button retry = new Button(this);
        retry.setText(R.string.offline_retry);
        retry.setAllCaps(false);
        retry.setTextColor(Color.WHITE);
        retry.setBackgroundColor(ACCENT);
        retry.setMinHeight(dp(52));
        retry.setOnClickListener(v -> showApp(opening != null ? opening : server + "/"));
        Button change = new Button(this);
        change.setText(R.string.offline_change);
        change.setAllCaps(false);
        change.setMinHeight(dp(52));
        change.setOnClickListener(v -> {
            saveServer(null);
            showSetup(null);
        });
        box.addView(message, spaced(0));
        box.addView(retry, spaced(24));
        box.addView(change, spaced(12));
        root.removeAllViews();
        root.addView(box, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
    }

    /** What the web app can ask of the app it is running in. */
    private final class AppBridge {
        @JavascriptInterface
        public String version() {
            return BuildConfig.VERSION_NAME;
        }

        @JavascriptInterface
        public String server() {
            return server;
        }

        /**
         * The web app says who is signed in (an empty value: nobody), so the reader can report progress.
         * Only pages of the reader's own server can reach this.
         */
        @JavascriptInterface
        public void session(String token) {
            SharedPreferences.Editor e = getSharedPreferences(PREFS, MODE_PRIVATE).edit();
            if (token != null && token.matches("fh_[A-Za-z0-9_-]+")) e.putString(KEY_SESSION, token);
            else e.remove(KEY_SESSION);
            e.apply();
        }

        /** Forget the server and ask for another. The sign-in kept for the old server stays with it. */
        @JavascriptInterface
        public void changeServer() {
            runOnUiThread(() -> {
                saveServer(null);
                showSetup(null);
            });
        }
    }

    @Override
    @SuppressWarnings("deprecation") // the platform's newer back API needs API 33; this covers every version we support
    public void onBackPressed() {
        if (web != null && web.canGoBack()) web.goBack();
        else super.onBackPressed();
    }

    // --- small view helpers ----------------------------------------------------------------

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }

    private LinearLayout column() {
        LinearLayout l = new LinearLayout(this);
        l.setOrientation(LinearLayout.VERTICAL);
        l.setPadding(dp(24), dp(40), dp(24), dp(24));
        return l;
    }

    private TextView text(String value, int sp, int colour) {
        TextView t = new TextView(this);
        t.setText(value);
        t.setTextSize(TypedValue.COMPLEX_UNIT_SP, sp);
        t.setTextColor(colour);
        return t;
    }

    private LinearLayout.LayoutParams spaced(int topDp) {
        LinearLayout.LayoutParams p = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        p.topMargin = dp(topDp);
        return p;
    }
}
