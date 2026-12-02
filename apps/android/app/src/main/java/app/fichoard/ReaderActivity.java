package app.fichoard;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.ResolveInfo;
import android.graphics.Bitmap;
import android.graphics.Color;
import android.graphics.Insets;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.WindowInsets;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;
import org.json.JSONTokener;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.Arrays;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * Reading inside the app: a story site's own page, with a bar underneath that says where the
 * story stands in the reader's hoard and keeps their place as they read.
 *
 * The page belongs to the site, and the site's scripts run in it. So the page is given nothing
 * worth taking: no server address, no sign-in, and no way to call the app. The app ASKS the
 * page what it shows (through a small script that only looks, assets/reader-page.js), and makes
 * every request to the reader's Fic Hoard server itself, from here, outside the page.
 */
public class ReaderActivity extends Activity {
    /** Debug builds only: the address to read the page as, so a test can show sample pages. */
    static final String EXTRA_READ_AS = "pretend";

    private static final Set<String> STORY_SITES = new HashSet<>(Arrays.asList("archiveofourown.org", "www.fanfiction.net", "m.fanfiction.net", "fanfiction.net"));
    /** How long a chapter's end must have been reachable before it counts as read (as in the browser script). */
    private static final long DWELL_MS = 4000;
    private static final long ASK_EVERY_MS = 1000;
    private static final int BRAND = Color.rgb(0x2A, 0x1F, 0x45);
    private static final int PAPER = Color.rgb(0xFB, 0xF7, 0xEF);
    private static final int ACCENT = Color.rgb(0x23, 0x7A, 0x52);

    private final Handler ui = new Handler(Looper.getMainLooper());
    private final ExecutorService io = Executors.newSingleThreadExecutor();
    private WebView web;
    private LinearLayout bar;
    private TextView status;
    private Button action;
    private Api api;
    private String readAs;
    private String testHost;
    private String pageScript;

    // What is known about the page on screen. All of it is touched on the main thread only.
    /** Goes up with every page load: an answer that belongs to an earlier page is dropped. */
    private int page;
    private boolean asked;
    private boolean ready;
    private boolean busy;
    private boolean marked;
    private long loadedAt;
    private long due;
    private JSONObject work;
    private int here;
    private JSONObject entry;
    private String site;
    private JSONArray listed;
    private final Map<String, JSONObject> mine = new HashMap<>();

    static boolean isStorySite(Uri u) {
        return u != null && "https".equalsIgnoreCase(u.getScheme()) && u.getHost() != null && STORY_SITES.contains(u.getHost().toLowerCase());
    }

    @Override
    @SuppressLint("SetJavaScriptEnabled")
    protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        Intent intent = getIntent();
        Uri target = intent.getData();
        if (target == null && intent.getStringExtra("url") != null) target = Uri.parse(intent.getStringExtra("url"));
        if (BuildConfig.DEBUG && target != null && intent.getStringExtra(EXTRA_READ_AS) != null) {
            readAs = intent.getStringExtra(EXTRA_READ_AS);
            testHost = target.getHost();
        }
        if (target == null || !stays(target)) {
            finish();
            return;
        }
        SharedPreferences prefs = getSharedPreferences(MainActivity.PREFS, MODE_PRIVATE);
        String server = prefs.getString(MainActivity.KEY_SERVER, null);
        String session = prefs.getString(MainActivity.KEY_SESSION, null);
        api = server != null && session != null ? new Api(server, session) : null;
        pageScript = asset("reader-page.js");

        FrameLayout root = new FrameLayout(this);
        root.setBackgroundColor(BRAND);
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
        LinearLayout column = new LinearLayout(this);
        column.setOrientation(LinearLayout.VERTICAL);

        LinearLayout top = row();
        Button back = plainButton(getString(R.string.reader_back));
        back.setOnClickListener(v -> finish());
        View gap = new View(this);
        Button outside = plainButton(getString(R.string.reader_outside));
        outside.setOnClickListener(v -> {
            String showing = web.getUrl();
            if (showing != null) openInBrowser(Uri.parse(showing));
        });
        top.addView(back, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        top.addView(gap, new LinearLayout.LayoutParams(0, 1, 1f));
        top.addView(outside, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        web = new WebView(this);
        web.setBackgroundColor(PAPER);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);   // the story sites need it, and so does the script that reads the page
        s.setDomStorageEnabled(true);
        s.setAllowFileAccess(false);
        s.setAllowContentAccess(false);
        s.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        s.setSupportMultipleWindows(false);
        // Behave as a browser does with a page made for a wide screen: fit it to the width, and let it be pinched.
        s.setUseWideViewPort(true);
        s.setLoadWithOverviewMode(true);
        s.setBuiltInZoomControls(true);
        s.setDisplayZoomControls(false);
        // Deliberately no addJavascriptInterface here: the page cannot call the app.
        web.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                Uri next = request.getUrl();
                if (stays(next)) return false;
                openOutside(next);
                return true;
            }

            @Override
            public void onPageStarted(WebView view, String url, Bitmap favicon) {
                newPage();
            }

            @Override
            public void onPageFinished(WebView view, String url) {
                view.evaluateJavascript(pageScript, null);
            }
        });

        bar = row();
        bar.setVisibility(View.GONE);
        status = new TextView(this);
        status.setTextColor(Color.WHITE);
        status.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
        action = new Button(this);
        action.setAllCaps(false);
        action.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
        action.setTextColor(Color.WHITE);
        action.setBackgroundColor(ACCENT);
        action.setMinHeight(dp(48));
        action.setMinimumHeight(dp(48));
        action.setPadding(dp(16), 0, dp(16), 0);
        LinearLayout.LayoutParams statusAt = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
        statusAt.rightMargin = dp(12);
        bar.addView(status, statusAt);
        bar.addView(action, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        column.addView(top, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        column.addView(web, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));
        column.addView(bar, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        root.addView(column, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        setContentView(root);
        web.loadUrl(target.toString());
    }

    @Override
    protected void onResume() {
        super.onResume();
        ui.removeCallbacks(ask);
        ui.postDelayed(ask, ASK_EVERY_MS);
    }

    @Override
    protected void onPause() {
        ui.removeCallbacks(ask);
        super.onPause();
    }

    @Override
    protected void onDestroy() {
        ui.removeCallbacks(ask);
        io.shutdownNow();
        if (web != null) web.destroy();
        super.onDestroy();
    }

    @Override
    @SuppressWarnings("deprecation") // the platform's newer back API needs API 33; this covers every version we support
    public void onBackPressed() {
        if (web != null && web.canGoBack()) web.goBack();
        else super.onBackPressed();
    }

    /** Pages of the story sites stay here; every other link goes to the device's browser. */
    private boolean stays(Uri u) {
        if (isStorySite(u)) return true;
        return testHost != null && u != null && testHost.equals(u.getHost());
    }

    // --- asking the page what it shows --------------------------------------------------------

    private final Runnable ask = new Runnable() {
        @Override
        public void run() {
            if (web != null && !isFinishing()) {
                final int asking = page;
                String as = readAs == null ? "null" : JSONObject.quote(readAs);
                web.evaluateJavascript("(function(){try{return typeof FicHoardPage==='undefined'?'':FicHoardPage.read(" + as + ")}catch(e){return ''}})()",
                        answer -> {
                            if (asking == page) seen(answer);
                        });
            }
            ui.postDelayed(this, ASK_EVERY_MS);
        }
    };

    private void newPage() {
        page++;
        asked = false;
        ready = false;
        busy = false;
        marked = false;
        due = 0;
        loadedAt = SystemClock.elapsedRealtime();
        work = null;
        entry = null;
        listed = null;
        mine.clear();
        say("", null, null);
    }

    /** `answer` is what the page reader returned, as JavaScript hands it over: a quoted string of JSON, or null. */
    private void seen(String answer) {
        try {
            Object value = new JSONTokener(answer == null ? "null" : answer).nextValue();
            if (!(value instanceof String) || ((String) value).isEmpty()) return; // the page is not ready to be asked yet
            JSONObject shown = new JSONObject((String) value);
            String kind = shown.optString("kind");
            if (!"story".equals(kind) && !"listing".equals(kind)) return;
            if (api == null) {
                say(getString(R.string.reader_signed_out), getString(R.string.reader_open_app), this::finish);
                return;
            }
            if ("story".equals(kind)) story(shown);
            else listing(shown);
        } catch (JSONException e) {
            // Not something the page reader says: ignore it and ask again.
        }
    }

    // --- a story page --------------------------------------------------------------------------

    private void story(JSONObject shown) throws JSONException {
        if (!asked) {
            asked = true;
            work = shown.getJSONObject("work");
            here = shown.getInt("here");
            say(getString(R.string.reader_looking), null, null);
            final JSONObject w = work;
            background(() -> {
                api.call("POST", "/observations", new JSONObject().put("works", new JSONArray().put(w)));
                JSONArray found = api.call("POST", "/library/lookup", new JSONObject().put("works", new JSONArray().put(ref(w)))).getJSONArray("entries");
                return found.length() > 0 ? found.getJSONObject(0) : null;
            }, found -> {
                entry = found;
                ready = true;
                showStory();
            });
            return;
        }
        if (!ready || busy || marked || entry == null) return;
        if (!shown.optBoolean("end")) {
            due = 0; // scrolled away again before the time was up
            return;
        }
        long now = SystemClock.elapsedRealtime();
        // A short chapter's end is on screen at once: give the reader time to actually read it.
        if (due == 0) due = Math.max(now, loadedAt + DWELL_MS);
        if (now < due) return;
        marked = true;
        final int before = entry.optInt("lastChapter");
        if (here <= before) return;
        final JSONObject w = work;
        final int chapter = here;
        background(() -> api.call("POST", "/progress", new JSONObject().put("work", ref(w)).put("chapter", chapter).put("client", "android").put("meta", w)),
                done -> {
                    entry = done;
                    say(getString(R.string.reader_marked, chapter, total(done)), getString(R.string.reader_undo), () -> undo(before));
                });
    }

    private void showStory() {
        if (entry == null) say(getString(R.string.reader_unhoarded), getString(R.string.reader_hoard_it), this::hoard);
        else say(getString(R.string.reader_hoarded, describe(entry)), null, null);
    }

    /** Put the story on the Reading shelf. Everything before this page counts as read; this chapter is marked at its end. */
    private void hoard() {
        final JSONObject w = work;
        final int upTo = here - 1;
        background(() -> {
            api.call("PUT", "/library", new JSONObject().put("work", ref(w)).put("status", "reading").put("meta", w));
            return api.call("POST", "/progress", new JSONObject().put("work", ref(w)).put("chapter", upTo).put("client", "android"));
        }, done -> {
            entry = done;
            // Start the wait again from now, as the browser script does: hoarding a story is not finishing its chapter.
            loadedAt = SystemClock.elapsedRealtime();
            due = 0;
            showStory();
        });
    }

    private void undo(int before) {
        final JSONObject w = work;
        background(() -> api.call("POST", "/progress", new JSONObject().put("work", ref(w)).put("chapter", before).put("reread", true).put("client", "android")),
                done -> {
                    entry = done;
                    say(getString(R.string.reader_undone, done.optInt("lastChapter"), total(done)), null, null);
                });
    }

    // --- a listing page ------------------------------------------------------------------------

    private void listing(JSONObject shown) throws JSONException {
        if (!asked) {
            asked = true;
            listed = shown.getJSONArray("works");
            site = shown.getString("site");
            say(getString(R.string.reader_looking), null, null);
            final JSONArray all = listed;
            background(() -> {
                JSONArray refs = new JSONArray();
                for (int from = 0; from < all.length(); from += 100) {
                    JSONArray some = new JSONArray();
                    for (int i = from; i < Math.min(all.length(), from + 100); i++) {
                        some.put(all.getJSONObject(i));
                        refs.put(ref(all.getJSONObject(i)));
                    }
                    api.call("POST", "/observations", new JSONObject().put("works", some));
                }
                return api.call("POST", "/library/lookup", new JSONObject().put("works", refs)).getJSONArray("entries");
            }, entries -> {
                for (int i = 0; i < entries.length(); i++) {
                    JSONObject e = entries.getJSONObject(i);
                    mine.put(e.getJSONObject("work").getString("siteWorkId"), e);
                }
                ready = true;
                drawMarks();
            });
            return;
        }
        if (!ready) return;
        JSONArray wanted = shown.optJSONArray("wanted");
        for (int i = 0; wanted != null && i < wanted.length(); i++) want(wanted.getString(i));
    }

    /** The reader pressed "+ Hoard" beside a listed story. */
    private void want(String id) throws JSONException {
        JSONObject meta = null;
        for (int i = 0; i < listed.length(); i++) {
            if (id.equals(listed.getJSONObject(i).optString("siteWorkId"))) meta = listed.getJSONObject(i);
        }
        if (meta == null) return;
        final JSONObject m = meta;
        background(() -> api.call("PUT", "/library", new JSONObject().put("work", ref(m)).put("status", "to_read").put("meta", m)),
                done -> {
                    mine.put(id, done);
                    drawMarks();
                });
    }

    /** Have the page draw the reader's shelf beside each story they have, and "+ Hoard" beside the rest. */
    private void drawMarks() throws JSONException {
        JSONObject marks = new JSONObject();
        for (Map.Entry<String, JSONObject> m : mine.entrySet()) {
            JSONObject e = m.getValue();
            marks.put(m.getKey(), new JSONObject().put("status", e.optString("status")).put("lastChapter", e.optInt("lastChapter"))
                    .put("chaptersPosted", e.getJSONObject("work").opt("chaptersPosted")).put("newChapters", e.optInt("newChapters")));
        }
        web.evaluateJavascript("FicHoardPage.mark(" + JSONObject.quote(marks.toString()) + ")", null);
        say(getString(R.string.reader_listing, mine.size(), listed.length()), null, null);
    }

    // --- talking to the reader's server, off the main thread -----------------------------------

    private interface Job<T> {
        T run() throws Exception;
    }

    private interface Then<T> {
        void accept(T result) throws JSONException;
    }

    private <T> void background(Job<T> job, Then<T> then) {
        final int asking = page;
        busy = true;
        action.setEnabled(false);
        io.execute(() -> {
            T result = null;
            Exception problem = null;
            try {
                result = job.run();
            } catch (Exception e) {
                problem = e;
            }
            final T r = result;
            final Exception p = problem;
            ui.post(() -> {
                if (asking != page || isFinishing() || isDestroyed()) return;
                busy = false;
                action.setEnabled(true);
                try {
                    if (p != null) failed(p);
                    else then.accept(r);
                } catch (JSONException e) {
                    failed(e);
                }
            });
        });
    }

    private void failed(Exception problem) {
        if (problem instanceof Api.Refused && ((Api.Refused) problem).status == 401) {
            api = null;
            say(getString(R.string.reader_signed_out), getString(R.string.reader_open_app), this::finish);
            return;
        }
        String why = problem instanceof Api.Refused ? problem.getMessage() : getString(R.string.reader_no_answer);
        // Trying again starts this page over: nothing was half done that the server does not already know.
        say(getString(R.string.reader_unreachable, why), getString(R.string.offline_retry), () -> {
            asked = false;
            ready = false;
            marked = false;
            mine.clear();
            say(getString(R.string.reader_looking), null, null);
        });
    }

    // --- small helpers ---------------------------------------------------------------------------

    private static JSONObject ref(JSONObject w) throws JSONException {
        return new JSONObject().put("site", w.getString("site")).put("siteWorkId", w.getString("siteWorkId"));
    }

    /** "Reading · chapter 3 of 12" */
    private String describe(JSONObject e) {
        return getString(R.string.reader_position, shelf(e.optString("status")), e.optInt("lastChapter"), total(e));
    }

    /** How many chapters the story has so far, or "?" when the server has not been told. */
    private static String total(JSONObject e) {
        JSONObject w = e.optJSONObject("work");
        Object posted = w == null ? null : w.opt("chaptersPosted");
        return posted instanceof Number ? String.valueOf(((Number) posted).intValue()) : "?";
    }

    private String shelf(String status) {
        switch (status) {
            case "reading": return getString(R.string.shelf_reading);
            case "to_read": return getString(R.string.shelf_to_read);
            case "waiting": return getString(R.string.shelf_waiting);
            case "finished": return getString(R.string.shelf_finished);
            case "dropped": return getString(R.string.shelf_dropped);
            default: return status;
        }
    }

    /** Show a line in the bar under the page, with at most one thing to press. An empty line hides the bar. */
    private void say(String text, String label, Runnable run) {
        if (bar == null) return;
        bar.setVisibility(text.isEmpty() ? View.GONE : View.VISIBLE);
        status.setText(text);
        action.setVisibility(label == null ? View.GONE : View.VISIBLE);
        action.setText(label == null ? "" : label);
        action.setOnClickListener(run == null ? null : v -> run.run());
    }

    private void openOutside(Uri target) {
        try {
            startActivity(new Intent(Intent.ACTION_VIEW, target).addCategory(Intent.CATEGORY_BROWSABLE));
        } catch (ActivityNotFoundException e) {
            Toast.makeText(this, R.string.no_browser, Toast.LENGTH_LONG).show();
        }
    }

    /** Open a story-site page in the device's browser, even when this app is set to open such links itself. */
    private void openInBrowser(Uri target) {
        Intent view = new Intent(Intent.ACTION_VIEW, target).addCategory(Intent.CATEGORY_BROWSABLE);
        ResolveInfo browser = getPackageManager().resolveActivity(new Intent(Intent.ACTION_VIEW, Uri.parse("https://example.com/")).addCategory(Intent.CATEGORY_BROWSABLE), 0);
        if (browser != null && browser.activityInfo != null && !getPackageName().equals(browser.activityInfo.packageName) && !"android".equals(browser.activityInfo.packageName)) {
            view.setPackage(browser.activityInfo.packageName);
        }
        try {
            startActivity(view);
        } catch (ActivityNotFoundException e) {
            Toast.makeText(this, R.string.no_browser, Toast.LENGTH_LONG).show();
        }
    }

    private String asset(String name) {
        try (InputStream in = getAssets().open(name); ByteArrayOutputStream out = new ByteArrayOutputStream()) {
            byte[] buf = new byte[8192];
            for (int n; (n = in.read(buf)) > 0; ) out.write(buf, 0, n);
            return new String(out.toByteArray(), StandardCharsets.UTF_8);
        } catch (IOException e) {
            throw new IllegalStateException("The app was built without " + name, e);
        }
    }

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }

    private LinearLayout row() {
        LinearLayout l = new LinearLayout(this);
        l.setOrientation(LinearLayout.HORIZONTAL);
        l.setGravity(Gravity.CENTER_VERTICAL);
        l.setBackgroundColor(BRAND);
        l.setPadding(dp(12), dp(4), dp(12), dp(4));
        return l;
    }

    private Button plainButton(String label) {
        Button b = new Button(this);
        b.setText(label);
        b.setAllCaps(false);
        b.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
        b.setTextColor(Color.WHITE);
        b.setBackgroundColor(Color.TRANSPARENT);
        b.setMinHeight(dp(48));
        b.setMinimumHeight(dp(48));
        return b;
    }
}
