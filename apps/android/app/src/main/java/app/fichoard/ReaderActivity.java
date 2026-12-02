package app.fichoard;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.app.AlertDialog;
import android.app.Dialog;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.ResolveInfo;
import android.content.res.Configuration;
import android.graphics.Bitmap;
import android.graphics.Color;
import android.graphics.Insets;
import android.graphics.drawable.ColorDrawable;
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
import android.view.Window;
import android.view.WindowInsets;
import android.webkit.JsResult;
import android.webkit.RenderProcessGoneDetail;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ScrollView;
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
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * Reading inside the app. A fic's chapter is shown in the READER VIEW: the text alone, in the
 * reader's own choice of colours and type (ReaderStyle), with the way to the next chapter at its
 * foot. Under it, a bar says where the fic stands in the reader's hoard and keeps their place.
 *
 * The chapter comes from the site's own page, which this device loads as a browser would and
 * keeps behind the reader view. That page is shown instead whenever it is not a chapter: a
 * listing, a sign-in, a question the site asks first. "Site page" shows it at any time.
 *
 * The site's page belongs to the site, and the site's scripts run in it. So it is given nothing
 * worth taking: no server address, no sign-in, and no way to call the app. The app ASKS the
 * page what it shows (through a small script that only looks, assets/reader-page.js), and makes
 * every request to the reader's Fic Hoard server itself, from here, outside the page. The
 * chapter's text goes from that page to the reader view and nowhere else: it is not kept, and
 * it is never sent to a server.
 */
public class ReaderActivity extends Activity {
    /** Debug builds only: the address to read the page as, so a test can show sample pages. */
    static final String EXTRA_READ_AS = "pretend";

    private static final Set<String> STORY_SITES = new HashSet<>(Arrays.asList("archiveofourown.org", "www.fanfiction.net", "m.fanfiction.net", "fanfiction.net"));
    private static final Pattern AO3_FIC = Pattern.compile("/works/(\\d{1,12})(?:/|$)");
    private static final Pattern FFN_FIC = Pattern.compile("^/s/(\\d{1,12})(?:/|$)");
    /** A "+ Hoard" on a listing counts only if the screen was touched this recently. */
    private static final long TOUCH_MS = 6000;
    /** How long a chapter's end must have been reachable before it counts as read (as in the browser script). */
    private static final long DWELL_MS = 4000;
    private static final long ASK_EVERY_MS = 1000;
    /** How long the page must have stood still before where it stands is worth remembering. */
    private static final long PLACE_STILL_MS = 2000;
    /** Where the reader stopped is told to the server even after this screen is gone: not on its own, short-lived thread. */
    private static final ExecutorService PLACES = Executors.newSingleThreadExecutor();
    private static final int BRAND = Color.rgb(0x2A, 0x1F, 0x45);
    private static final int PAPER = Color.rgb(0xFB, 0xF7, 0xEF);
    private static final int ACCENT = Color.rgb(0x23, 0x7A, 0x52);
    private static final int QUIET = Color.rgb(0x41, 0x35, 0x66);

    private final Handler ui = new Handler(Looper.getMainLooper());
    private final ExecutorService io = Executors.newSingleThreadExecutor();
    private WebView web;
    /** The reader view: the chapter laid out by this app. It runs no scripts. */
    private WebView reading;
    private Button textButton;
    private Button modeButton;
    private Button outside;
    private SharedPreferences prefs;
    private ReaderStyle style;
    /** The reader's choice between the reader view and the site's page, kept between visits. */
    private boolean preferReader;
    private boolean readerShowing;
    /** True once the chapter (not a notice) is laid out in the reader view. */
    private boolean readingReady;
    /** Where to put the reader view back after it is laid out again: how far through the chapter, 0 to 1. */
    private float restore;
    private LinearLayout bar;
    private TextView status;
    private Button action;
    private Api api;
    private String readAs;
    private String testHost;
    /** In a test: the address the next page is to be read as. */
    private String readNextAs;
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
    /** The site's page has finished loading. */
    private boolean finished;
    private boolean chapterAsked;
    /** The chapter on the site's page, as the page reader handed it over; null when there is none. */
    private JSONObject chapter;
    /** How many times in a row the finished page has turned out not to be a chapter. */
    private int notChapter;
    /** When this page was left for the chapter it is only the way to (0: it was not). */
    private long forwardedAt;
    /** When the site's page was last touched. */
    private long touchedAt;
    /** How far through the chapter to open the reader view, once: the place kept when the screen was rebuilt. */
    private float resume;
    /** On a listing that goes on over several pages: the address of the next one, as the page reader found it. */
    private String nextPage;
    /** True once this page has been taken to the place the reader stopped at before, or been found to have none. */
    private boolean returned;
    /** How far through the chapter the page was when last looked at, since when it has stood there, and what the server was last told. */
    private float placeNow = -1f;
    private long placeSince;
    private float placeTold;
    private int night;

    static boolean isStorySite(Uri u) {
        return u != null && "https".equalsIgnoreCase(u.getScheme()) && u.getHost() != null && STORY_SITES.contains(u.getHost().toLowerCase(Locale.ROOT));
    }

    @Override
    @SuppressLint({"SetJavaScriptEnabled", "ClickableViewAccessibility"})
    protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        Intent intent = getIntent();
        Uri target = intent.getData();
        if (BuildConfig.DEBUG && target == null && intent.getStringExtra("url") != null) target = Uri.parse(intent.getStringExtra("url"));
        if (BuildConfig.DEBUG && target != null && intent.getStringExtra(EXTRA_READ_AS) != null) {
            readAs = intent.getStringExtra(EXTRA_READ_AS);
            testHost = target.getHost();
        }
        // The screen was rebuilt (the system took the app's memory back while it was out of sight):
        // the page the reader was on, and how far through it, not the page they first opened.
        if (saved != null && saved.getString("url") != null) {
            target = Uri.parse(saved.getString("url"));
            resume = saved.getFloat("place", 0f);
        }
        night = getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK;
        if (target == null || !stays(target)) {
            finish();
            return;
        }
        prefs = getSharedPreferences(MainActivity.PREFS, MODE_PRIVATE);
        style = ReaderStyle.load(prefs);
        preferReader = prefs.getBoolean("reader.view", true);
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
        outside = plainButton(getString(R.string.reader_outside));
        outside.setOnClickListener(v -> {
            String showing = web.getUrl();
            if (showing != null) openInBrowser(Uri.parse(showing));
        });
        textButton = plainButton(getString(R.string.reader_text));
        textButton.setOnClickListener(v -> textPanel());
        modeButton = plainButton(getString(R.string.reader_site_page));
        modeButton.setOnClickListener(v -> {
            preferReader = !readerShowing;
            prefs.edit().putBoolean("reader.view", preferReader).apply();
            if (preferReader) {
                showReader();
                render(restore); // back where the reader view was left
            } else {
                restore = place();
                showSite();
            }
        });
        top.addView(back, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        top.addView(gap, new LinearLayout.LayoutParams(0, 1, 1f));
        top.addView(textButton, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        top.addView(modeButton, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));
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
        web.setOnTouchListener((v, ev) -> {
            touchedAt = SystemClock.elapsedRealtime();
            return false;
        });
        web.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                Uri next = request.getUrl();
                if (stays(next)) return false;
                // Out to the browser only for a link the reader pressed, and only to a web page or an
                // email address: a page cannot start another app by itself.
                String scheme = next == null || next.getScheme() == null ? "" : next.getScheme().toLowerCase(Locale.ROOT);
                if (request.hasGesture() && (scheme.equals("https") || scheme.equals("http") || scheme.equals("mailto"))) openOutside(next);
                return true;
            }

            @Override
            public boolean onRenderProcessGone(WebView view, RenderProcessGoneDetail detail) {
                finish(); // the page's own process died (the system needed its memory): close the reader, not the app
                return true;
            }

            @Override
            public void onPageStarted(WebView view, String url, Bitmap favicon) {
                newPage();
            }

            @Override
            public void onPageFinished(WebView view, String url) {
                view.evaluateJavascript(pageScript, null);
                finished = true;
            }
        });

        // A site's page asks before some things ("Are you sure?"). A web view answers "no" by itself.
        web.setWebChromeClient(new WebChromeClient() {
            @Override
            public boolean onJsConfirm(WebView view, String url, String message, JsResult result) {
                new AlertDialog.Builder(ReaderActivity.this).setMessage(message)
                        .setPositiveButton(R.string.ask_yes, (d, w) -> result.confirm())
                        .setNegativeButton(R.string.ask_no, (d, w) -> result.cancel())
                        .setOnCancelListener(d -> result.cancel()).show();
                return true;
            }

            @Override
            public boolean onJsAlert(WebView view, String url, String message, JsResult result) {
                new AlertDialog.Builder(ReaderActivity.this).setMessage(message)
                        .setPositiveButton(R.string.ask_ok, (d, w) -> result.confirm())
                        .setOnCancelListener(d -> result.cancel()).show();
                return true;
            }
        });

        reading = new WebView(this);
        reading.setBackgroundColor(style.paper(this));
        WebSettings r = reading.getSettings();
        r.setJavaScriptEnabled(false);  // the reader view only shows text: nothing in it can run
        r.setAllowFileAccess(false);
        r.setAllowContentAccess(false);
        r.setMixedContentMode(WebSettings.MIXED_CONTENT_NEVER_ALLOW);
        r.setSupportZoom(false);        // the size of the text is the reader's setting, under "Adjust text"
        r.setSupportMultipleWindows(false);
        reading.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                Uri next = request.getUrl();
                String to = next == null ? "" : next.toString();
                if (to.equals(ReaderStyle.NEXT) || to.equals(ReaderStyle.PREV)) {
                    String which = to.equals(ReaderStyle.NEXT) ? "next" : "prev";
                    String chapterUrl = chapter == null || chapter.isNull(which) ? null : chapter.optString(which);
                    if (chapterUrl != null && stays(Uri.parse(chapterUrl))) web.loadUrl(chapterUrl);
                } else if (stays(next)) {
                    web.loadUrl(to); // a link to another page of a fic site: fetched behind, shown here if it is a chapter
                } else if (next != null && ("https".equals(next.getScheme()) || "http".equals(next.getScheme()))) {
                    openOutside(next);
                }
                return true;
            }

            @Override
            public boolean onRenderProcessGone(WebView view, RenderProcessGoneDetail detail) {
                finish();
                return true;
            }

            @Override
            public void onPageFinished(WebView view, String url) {
                final int showing = page;
                final float to = restore;
                final boolean isChapter = chapter != null;
                // Wait until the text has really been laid out: only then is its length known.
                view.postVisualStateCallback(showing, new WebView.VisualStateCallback() {
                    @Override
                    public void onComplete(long id) {
                        if (id != page || reading == null) return;
                        int range = readingRange();
                        if (to > 0 && range > 0) reading.scrollTo(0, Math.round(to * range));
                        readingReady = isChapter;
                    }
                });
            }
        });
        reading.setVisibility(View.GONE);
        FrameLayout stage = new FrameLayout(this);
        stage.addView(web, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        stage.addView(reading, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));

        bar = row();
        bar.setMinimumHeight(dp(56)); // the same height with or without a button, and clear of the gesture bar
        bar.setVisibility(View.GONE);
        status = new TextView(this);
        status.setAccessibilityLiveRegion(View.ACCESSIBILITY_LIVE_REGION_POLITE); // a screen reader says it when it changes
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
        column.addView(stage, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));
        column.addView(bar, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        root.addView(column, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        setContentView(root);
        // The reader view from the start, saying the page is on its way. If the page turns out not to be a
        // chapter, the site's page is shown instead.
        if (preferReader) showReader();
        buttons();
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
        // Leaving the chapter part-way: this is the moment its place is wanted most.
        if (returned && entry != null && !marked) {
            float at = readerShowing && readingReady ? place() : placeNow;
            if (at >= 0 && Math.abs(at - placeTold) >= 0.005f) tellPlace(at);
        }
        super.onPause();
    }

    @Override
    protected void onSaveInstanceState(Bundle out) {
        super.onSaveInstanceState(out);
        String at = web == null ? null : web.getUrl();
        if (at == null) return;
        out.putString("url", at);
        out.putFloat("place", readerShowing ? place() : 0f);
    }

    @Override
    public void onConfigurationChanged(Configuration now) {
        super.onConfigurationChanged(now);
        int mode = now.uiMode & Configuration.UI_MODE_NIGHT_MASK;
        if (mode == night) return;
        night = mode;
        // "Match phone": the phone went dark or light while the chapter was open.
        if (reading != null && style != null && readerShowing) restyle();
    }

    @Override
    protected void onDestroy() {
        ui.removeCallbacks(ask);
        io.shutdownNow();
        if (web != null) web.destroy();
        if (reading != null) reading.destroy();
        reading = null;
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
            String at = web == null ? null : web.getUrl();
            // Only a page of a fic site is ever asked: whatever else the view may have been taken to is not.
            if (at != null && stays(Uri.parse(at)) && !isFinishing()) {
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
        finished = false;
        chapterAsked = false;
        chapter = null;
        notChapter = 0;
        forwardedAt = 0;
        if (readNextAs != null) {
            readAs = readNextAs;
            readNextAs = null;
        }
        restore = 0; // a place kept in one chapter is not a place in the next
        returned = false;
        nextPage = null;
        placeNow = -1f;
        placeTold = 0f;
        say("", null, null);
        // Going from one chapter to the next: the reader view stays, and says the chapter is on its way.
        if (readerShowing) render(0);
        buttons();
    }

    // --- the reader view -----------------------------------------------------------------------

    private void showReader() {
        readerShowing = true;
        reading.setVisibility(View.VISIBLE);
        web.setVisibility(View.INVISIBLE);
        buttons();
    }

    private void showSite() {
        readerShowing = false;
        reading.setVisibility(View.GONE);
        web.setVisibility(View.VISIBLE);
        buttons();
    }

    /** Which of the buttons above the page apply to what is on screen. */
    private void buttons() {
        if (modeButton == null) return;
        textButton.setVisibility(readerShowing ? View.VISIBLE : View.GONE);
        outside.setVisibility(readerShowing ? View.GONE : View.VISIBLE);
        modeButton.setText(readerShowing ? R.string.reader_site_page : R.string.reader_reader_view);
        modeButton.setVisibility(readerShowing || chapter != null ? View.VISIBLE : View.GONE);
    }

    /** Lay the chapter out in the reader view (or say it is on its way), `keep` of the way through it. */
    private void render(float keep) {
        readingReady = false;
        restore = keep;
        reading.setBackgroundColor(style.paper(this));
        String html = chapter != null ? style.page(this, chapter) : style.notice(this, getString(R.string.reader_loading));
        reading.loadDataWithBaseURL("https://reader.fichoard.invalid/", html, "text/html", "utf-8", null);
    }

    /** How far the reader view can be scrolled, in screen pixels. */
    private int readingRange() {
        return Math.round(reading.getContentHeight() * getResources().getDisplayMetrics().density) - reading.getHeight();
    }

    /** True once the last of the chapter's text has come up into view in the reader view. */
    private boolean readingAtEnd() {
        if (!readingReady || chapter == null) return false;
        int range = readingRange();
        int foot = Math.round(ReaderStyle.foot(chapter) * getResources().getDisplayMetrics().density);
        return reading.getScrollY() >= range - foot;
    }

    private void askChapter() {
        final int asking = page;
        String as = readAs == null ? "null" : JSONObject.quote(readAs);
        web.evaluateJavascript("(function(){try{return FicHoardPage.chapter(" + as + ")}catch(e){return ''}})()", answer -> {
            if (asking != page || reading == null) return;
            try {
                Object value = new JSONTokener(answer == null ? "null" : answer).nextValue();
                if (value instanceof String && !((String) value).isEmpty()) chapter = new JSONObject((String) value);
            } catch (JSONException e) {
                chapter = null;
            }
            if (chapter == null) {
                if (readerShowing) showSite(); // a fic page whose text could not be read: its own page is the fallback
            } else if (preferReader) {
                showReader();
                render(resume);
                resume = 0;
                // The time a short chapter must stay on screen runs from when it can be read.
                loadedAt = SystemClock.elapsedRealtime();
                due = 0;
            }
            buttons();
        });
    }

    // --- "Text": how the reader view looks -----------------------------------------------------

    private interface Pick {
        void at(int index);
    }

    /** How far through the chapter the reader view is, 0 to 1. */
    private float place() {
        int range = readingRange();
        return readingReady && range > 0 ? Math.max(0f, Math.min(1f, reading.getScrollY() / (float) range)) : restore;
    }

    private void restyle() {
        style.save(prefs);
        render(place());
    }

    private void textPanel() {
        final Dialog panel = new Dialog(this);
        panel.requestWindowFeature(Window.FEATURE_NO_TITLE);
        LinearLayout col = new LinearLayout(this);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(dp(14), dp(8), dp(14), dp(14));

        LinearLayout head = new LinearLayout(this);
        head.setGravity(Gravity.CENTER_VERTICAL);
        TextView title = new TextView(this);
        title.setText(R.string.text_title);
        title.setTextColor(Color.WHITE);
        title.setTextSize(TypedValue.COMPLEX_UNIT_SP, 16);
        Button done = plainButton(getString(R.string.text_done));
        done.setOnClickListener(v -> panel.dismiss());
        head.addView(title, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        head.addView(done, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        col.addView(head);

        choices(col, R.string.text_theme, new int[]{R.string.text_theme_system, R.string.text_theme_light, R.string.text_theme_sepia, R.string.text_theme_dark, R.string.text_theme_black},
                indexOf(ReaderStyle.THEMES, style.theme), i -> style.theme = ReaderStyle.THEMES[i]);
        choices(col, R.string.text_font, new int[]{R.string.text_font_serif, R.string.text_font_sans, R.string.text_font_mono},
                indexOf(ReaderStyle.FONTS, style.font), i -> style.font = ReaderStyle.FONTS[i]);

        // Size: one step at a time, with the size in between.
        LinearLayout sizeRow = settingRow(col, R.string.text_size);
        final TextView sizeNow = new TextView(this);
        sizeNow.setTextColor(Color.WHITE);
        sizeNow.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
        sizeNow.setGravity(Gravity.CENTER);
        sizeNow.setText(String.valueOf(style.size));
        Button smaller = choice("−", false);
        smaller.setContentDescription(getString(R.string.text_smaller));
        Button larger = choice("+", false);
        larger.setContentDescription(getString(R.string.text_larger));
        View.OnClickListener step = v -> {
            style.size = Math.max(ReaderStyle.SIZE_MIN, Math.min(ReaderStyle.SIZE_MAX, style.size + (v == larger ? 1 : -1)));
            sizeNow.setText(String.valueOf(style.size));
            restyle();
        };
        smaller.setOnClickListener(step);
        larger.setOnClickListener(step);
        sizeRow.addView(smaller, choiceAt());
        sizeRow.addView(sizeNow, choiceAt());
        sizeRow.addView(larger, choiceAt());

        choices(col, R.string.text_weight, new int[]{R.string.text_weight_300, R.string.text_weight_400, R.string.text_weight_500, R.string.text_weight_700},
                indexOf(ReaderStyle.WEIGHTS, style.weight), i -> style.weight = ReaderStyle.WEIGHTS[i]);
        choices(col, R.string.text_spacing, new int[]{R.string.text_spacing_0, R.string.text_spacing_1, R.string.text_spacing_2, R.string.text_spacing_3},
                indexOf(ReaderStyle.SPACINGS, style.spacing), i -> style.spacing = ReaderStyle.SPACINGS[i]);
        choices(col, R.string.text_margin, new int[]{R.string.text_margin_0, R.string.text_margin_1, R.string.text_margin_2},
                indexOf(ReaderStyle.MARGINS, style.margin), i -> style.margin = ReaderStyle.MARGINS[i]);
        choices(col, R.string.text_align, new int[]{R.string.text_align_ragged, R.string.text_align_justified},
                style.justify ? 1 : 0, i -> style.justify = i == 1);
        choices(col, R.string.text_colours, new int[]{R.string.text_colours_writer, R.string.text_colours_plain},
                style.colours ? 0 : 1, i -> style.colours = i == 0);

        ScrollView scroll = new ScrollView(this);
        scroll.addView(col);
        panel.setContentView(scroll);
        Window w = panel.getWindow();
        if (w != null) {
            // At the foot of the screen, with the chapter still in view above it: every change shows at once.
            w.setBackgroundDrawable(new ColorDrawable(BRAND));
            w.setGravity(Gravity.BOTTOM);
            w.setLayout(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            w.clearFlags(android.view.WindowManager.LayoutParams.FLAG_DIM_BEHIND);
        }
        panel.show();
    }

    private static int indexOf(String[] all, String value) {
        for (int i = 0; i < all.length; i++) if (all[i].equals(value)) return i;
        return 0;
    }

    private static int indexOf(int[] all, int value) {
        for (int i = 0; i < all.length; i++) if (all[i] == value) return i;
        return 1;
    }

    /** One setting: its name, then a row for its choices. */
    private LinearLayout settingRow(LinearLayout col, int label) {
        LinearLayout row = new LinearLayout(this);
        row.setGravity(Gravity.CENTER_VERTICAL);
        TextView name = new TextView(this);
        name.setText(label);
        name.setTextColor(Color.WHITE);
        name.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        row.addView(name, new LinearLayout.LayoutParams(dp(92), ViewGroup.LayoutParams.WRAP_CONTENT));
        LinearLayout.LayoutParams at = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        at.topMargin = dp(4);
        col.addView(row, at);
        return row;
    }

    private LinearLayout.LayoutParams choiceAt() {
        LinearLayout.LayoutParams at = new LinearLayout.LayoutParams(0, dp(48), 1f);
        at.leftMargin = dp(3);
        return at;
    }

    private Button choice(String label, boolean chosen) {
        Button b = new Button(this);
        b.setText(label);
        b.setAllCaps(false);
        b.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        b.setTextColor(Color.WHITE);
        b.setPadding(dp(2), 0, dp(2), 0);
        b.setMinWidth(0);
        b.setMinimumWidth(0);
        b.setBackgroundColor(chosen ? ACCENT : QUIET);
        return b;
    }

    /** A setting with a few named choices, one of them chosen. Choosing one shows in the chapter at once. */
    private void choices(LinearLayout col, int label, int[] names, int chosen, Pick pick) {
        LinearLayout row = settingRow(col, label);
        final Button[] all = new Button[names.length];
        for (int i = 0; i < names.length; i++) {
            final int index = i;
            all[i] = choice(getString(names[i]), i == chosen);
            all[i].setSelected(i == chosen);
            all[i].setOnClickListener(v -> {
                for (int j = 0; j < all.length; j++) {
                    all[j].setBackgroundColor(j == index ? ACCENT : QUIET);
                    all[j].setSelected(j == index);
                }
                pick.at(index);
                restyle();
            });
            row.addView(all[i], choiceAt());
        }
    }

    /** `answer` is what the page reader returned, as JavaScript hands it over: a quoted string of JSON, or null. */
    private void seen(String answer) {
        try {
            Object value = new JSONTokener(answer == null ? "null" : answer).nextValue();
            if (!(value instanceof String) || ((String) value).isEmpty()) return; // the page is not ready to be asked yet
            JSONObject shown = new JSONObject((String) value);
            // The page's scripts could have written this answer. So which site this is, and which fic,
            // is taken from the address the page was loaded from: the answer is used only where it agrees.
            String[] where = where();
            if (where == null) return;
            String kind = shown.optString("kind");
            boolean isStory = "story".equals(kind);
            if (!isStory && !"listing".equals(kind)) {
                // A chapter list opened for one chapter ("Continue at chapter 12"): on to that chapter,
                // in place of the list, so that Back does not come back to it.
                String onward = shown.isNull("forward") ? "" : shown.optString("forward");
                if (forwardedAt == 0 && !onward.isEmpty() && leadsOn(where, Uri.parse(onward))) {
                    forwardedAt = SystemClock.elapsedRealtime();
                    String to = onward;
                    if (BuildConfig.DEBUG && testHost != null) {
                        // A test's own pages stand in for the site: the chapter comes from them, and is read as the site's.
                        to = Uri.parse(web.getUrl()).buildUpon().path(Uri.parse(onward).getPath() + "/").clearQuery().fragment(null).build().toString();
                        readNextAs = onward;
                    }
                    web.evaluateJavascript("location.replace(" + JSONObject.quote(to) + ")", null);
                    return;
                }
                if (forwardedAt != 0 && SystemClock.elapsedRealtime() - forwardedAt < 8000) return; // on its way
            }
            // The reader view was waiting for a chapter, and the page turned out to be something else
            // (a question the site asks first, a sign-in, a listing): show the site's page.
            if (!isStory && finished && readerShowing && ++notChapter >= 2) {
                showSite();
                // A fic's address, but no fic on the page: the site wants an answer first.
                if (shown.optBoolean("fic")) say(getString(R.string.reader_needs_you), null, null);
            }
            if (!isStory && !"listing".equals(kind)) return;
            // The reader view does not need an account: the chapter is asked for either way.
            if (isStory && !chapterAsked) {
                chapterAsked = true;
                askChapter();
            }
            if (api == null) {
                say(getString(R.string.reader_signed_out), getString(R.string.reader_open_app), this::finish);
                return;
            }
            if (isStory) story(shown, where);
            else listing(shown, where);
        } catch (JSONException e) {
            // Not something the page reader says: ignore it and ask again.
        }
    }

    // --- a story page --------------------------------------------------------------------------

    /**
     * The site and, when the address names one, the fic of the page on screen: {site, id or null}.
     * Null when the page is not on a fic site.
     */
    private String[] where() {
        String at = readAs != null ? readAs : (web == null ? null : web.getUrl());
        Uri u = at == null ? null : Uri.parse(at);
        if (u == null || u.getHost() == null || u.getPath() == null) return null;
        String host = u.getHost().toLowerCase(Locale.ROOT);
        if (!STORY_SITES.contains(host)) return null;
        boolean ao3 = host.equals("archiveofourown.org");
        Matcher m = (ao3 ? AO3_FIC : FFN_FIC).matcher(u.getPath());
        return new String[] { ao3 ? "ao3" : "ffn", m.find() ? m.group(1) : null };
    }

    /** True for the address of a chapter of the fic whose chapter list is on screen, and nothing else. */
    private boolean leadsOn(String[] where, Uri to) {
        return "ao3".equals(where[0]) && where[1] != null && isStorySite(to) && "archiveofourown.org".equalsIgnoreCase(to.getHost())
                && to.getPath() != null && to.getPath().matches("/works/" + where[1] + "/chapters/\\d{1,12}");
    }

    private void story(JSONObject shown, String[] where) throws JSONException {
        if (!asked) {
            JSONObject said = shown.getJSONObject("work");
            int at = shown.optInt("here", 0);
            // A page that claims to be another fic than its address says, or a chapter no fic has: nothing is reported.
            if (where[1] == null || !where[0].equals(said.optString("site")) || !where[1].equals(said.optString("siteWorkId")) || at < 1 || at > 100_000) return;
            asked = true;
            work = said;
            here = at;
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
        keepPlace(shown);
        // In the reader view the end of the chapter is the end of what this app laid out, not of the site's page.
        if (!(readerShowing ? readingAtEnd() : shown.optBoolean("end"))) {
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

    // --- where the reader stopped inside the chapter ---------------------------------------------

    /**
     * Looked at once a second while a chapter that is not yet read is open. The first time, the
     * page is taken to where the reader stopped before, if they did. After that, wherever the
     * page comes to rest is told to the server, for the next time and for their other devices.
     */
    private void keepPlace(JSONObject shown) {
        if (here <= entry.optInt("lastChapter") || shown.optBoolean("whole")) return;
        float now = readerShowing ? (readingReady ? place() : -1f) : (float) shown.optDouble("at", -1);
        if (now < 0) return;
        long t = SystemClock.elapsedRealtime();
        if (!returned) {
            returned = true;
            placeNow = now;
            placeSince = t;
            JSONObject kept = entry.optJSONObject("place");
            float to = kept != null && kept.optInt("chapter") == here ? (float) kept.optDouble("fraction", 0) : 0f;
            placeTold = to;
            // Nothing worth going back to, or the reader has already moved by themselves.
            if (to < 0.02f || now > 0.02f) return;
            goTo(to);
            placeNow = to;
            say(getString(R.string.reader_returned, Math.max(1, Math.round(to * 100)), here), getString(R.string.reader_start_again), () -> {
                goTo(0f);
                showStory();
            });
            return;
        }
        if (Math.abs(now - placeNow) > 0.002f) {
            placeNow = now;
            placeSince = t;
            return;
        }
        if (t - placeSince >= PLACE_STILL_MS && Math.abs(now - placeTold) >= 0.01f) tellPlace(now);
    }

    private void goTo(float through) {
        if (readerShowing) reading.scrollTo(0, Math.round(through * Math.max(0, readingRange())));
        else web.evaluateJavascript("(function(){try{FicHoardPage.goTo(" + through + ")}catch(e){}})()", null);
    }

    /** Best effort: a place that could not be told is told the next time the page comes to rest. */
    private void tellPlace(float through) {
        final float before = placeTold;
        placeTold = through;
        final JSONObject w = work;
        final int in = here;
        final Api server = api;
        PLACES.execute(() -> {
            try {
                server.call("PUT", "/library/" + Uri.encode(w.getString("site")) + "/" + Uri.encode(w.getString("siteWorkId")) + "/place",
                        new JSONObject().put("chapter", in).put("fraction", Math.round(through * 1000) / 1000.0));
            } catch (Exception e) {
                ui.post(() -> {
                    if (placeTold == through) placeTold = before;
                });
            }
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

    private void listing(JSONObject shown, String[] where) throws JSONException {
        if (!asked) {
            JSONArray said = shown.getJSONArray("works");
            JSONArray real = new JSONArray();
            for (int i = 0; i < said.length() && real.length() < 500; i++) {
                JSONObject w = said.optJSONObject(i);
                if (w != null && where[0].equals(w.optString("site")) && w.optString("siteWorkId").matches("\\d{1,12}")) real.put(w);
            }
            if (real.length() == 0) return;
            asked = true;
            listed = real;
            site = where[0];
            String next = shown.isNull("next") ? null : shown.optString("next", null);
            // Only on to another page of the same site: what a page says about itself is not taken on trust.
            Uri onward = next == null ? null : Uri.parse(next);
            nextPage = isStorySite(onward) && "ao3".equals(where[0]) == "archiveofourown.org".equalsIgnoreCase(onward.getHost()) ? next : null;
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
        // "+ Hoard" is pressed with a finger: a page that says it was pressed, when the screen was not
        // touched, is not believed.
        JSONArray wanted = shown.optJSONArray("wanted");
        if (wanted == null || SystemClock.elapsedRealtime() - touchedAt > TOUCH_MS) return;
        for (int i = 0; i < wanted.length() && i < 3; i++) want(wanted.getString(i));
    }

    /** The reader pressed "+ Hoard" beside a listed story. */
    private void want(String id) throws JSONException {
        JSONObject meta = null;
        for (int i = 0; i < listed.length(); i++) {
            if (id.equals(listed.getJSONObject(i).optString("siteWorkId"))) meta = listed.getJSONObject(i);
        }
        if (meta == null) return;
        final JSONObject m = meta;
        // No shelf is named: a new fic lands on To read, and one hoarded since the page was drawn stays where it is.
        background(() -> api.call("PUT", "/library", new JSONObject().put("work", ref(m)).put("meta", m)),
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
        int rest = listed.length() - mine.size();
        if (rest <= 0 && nextPage != null) say(getString(R.string.reader_listing, mine.size(), listed.length()), getString(R.string.reader_next_page), () -> web.loadUrl(nextPage));
        else if (rest <= 0) say(getString(R.string.reader_listing, mine.size(), listed.length()), null, null);
        else say(getString(R.string.reader_listing, mine.size(), listed.length()), getResources().getQuantityString(mine.isEmpty() ? R.plurals.reader_hoard_all : R.plurals.reader_hoard_rest, rest, rest), this::chooseShelf);
    }

    /** The whole page at once: what makes a page of bookmarks, or of reading history, quick to bring in. */
    private void chooseShelf() {
        final String[] shelves = {"to_read", "reading", "waiting", "finished"};
        String[] names = new String[shelves.length];
        for (int i = 0; i < shelves.length; i++) names[i] = shelf(shelves[i]);
        int rest = listed.length() - mine.size();
        new AlertDialog.Builder(this)
                .setTitle(getResources().getQuantityString(R.plurals.reader_which_shelf, rest, rest))
                .setItems(names, (dialog, which) -> hoardRest(shelves[which]))
                .setNegativeButton(android.R.string.cancel, null)
                .show();
    }

    private void hoardRest(String status) {
        final JSONArray all = listed;
        final JSONArray works = new JSONArray();
        final JSONArray refs = new JSONArray();
        try {
            for (int i = 0; i < all.length(); i++) {
                JSONObject w = all.getJSONObject(i);
                if (mine.containsKey(w.optString("siteWorkId"))) continue;
                works.put(new JSONObject().put("work", ref(w)));
                refs.put(ref(w));
            }
        } catch (JSONException e) {
            return;
        }
        if (works.length() == 0) return;
        background(() -> {
            // An import only adds: a fic hoarded elsewhere since this page was drawn stays as it is.
            api.call("POST", "/library/import", new JSONObject().put("status", status).put("works", works));
            return api.call("POST", "/library/lookup", new JSONObject().put("works", refs)).getJSONArray("entries");
        }, entries -> {
            for (int i = 0; i < entries.length(); i++) {
                JSONObject e = entries.getJSONObject(i);
                mine.put(e.getJSONObject("work").getString("siteWorkId"), e);
            }
            drawMarks();
        });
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
        // Each says what pressing it does, in words, so the row has to stay narrow another way: no wide
        // margins around the words, and on a small screen or with large type a label takes two lines.
        b.setMinWidth(dp(48));
        b.setMinimumWidth(dp(48));
        b.setPadding(dp(10), 0, dp(10), 0);
        b.setMaxLines(2);
        return b;
    }
}
