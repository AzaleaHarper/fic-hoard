package app.fichoard;

import android.content.Context;
import android.content.SharedPreferences;
import android.content.res.Configuration;
import android.graphics.Color;
import android.text.TextUtils;

import org.json.JSONArray;
import org.json.JSONObject;

/**
 * How the reader view looks: the reader's own choice of colours and type, kept on this device,
 * and the page that shows a chapter in them.
 *
 * The page is built here, from text the page reader has already made safe (formatting only).
 * It is shown in a view that runs no scripts at all, and it carries a policy that lets it load
 * pictures and nothing else, so a chapter can only ever be read.
 */
final class ReaderStyle {
    static final String[] THEMES = {"system", "light", "sepia", "dark", "black"};
    static final String[] FONTS = {"serif", "sans", "mono"};
    static final int[] WEIGHTS = {300, 400, 500, 700};
    static final String[] SPACINGS = {"1.35", "1.55", "1.75", "2"};
    static final int[] MARGINS = {12, 22, 40};
    static final int SIZE_MIN = 13;
    static final int SIZE_MAX = 32;
    /** Links in the reader view that mean "the chapter before" and "the chapter after". */
    static final String PREV = "fichoard://chapter/previous";
    static final String NEXT = "fichoard://chapter/next";

    String theme = "system";
    String font = "serif";
    int size = 18;
    int weight = 400;
    String spacing = "1.55";
    int margin = 22;
    boolean justify;
    /** Show the colours a writer gave their text. */
    boolean colours = true;

    static ReaderStyle load(SharedPreferences p) {
        ReaderStyle s = new ReaderStyle();
        s.theme = oneOf(p.getString("reader.theme", s.theme), THEMES, s.theme);
        s.font = oneOf(p.getString("reader.font", s.font), FONTS, s.font);
        s.size = Math.max(SIZE_MIN, Math.min(SIZE_MAX, p.getInt("reader.size", s.size)));
        s.weight = p.getInt("reader.weight", s.weight);
        s.spacing = oneOf(p.getString("reader.spacing", s.spacing), SPACINGS, s.spacing);
        s.margin = p.getInt("reader.margin", s.margin);
        s.justify = p.getBoolean("reader.justify", false);
        s.colours = p.getBoolean("reader.colours", true);
        return s;
    }

    void save(SharedPreferences p) {
        p.edit().putString("reader.theme", theme).putString("reader.font", font).putInt("reader.size", size).putInt("reader.weight", weight)
                .putString("reader.spacing", spacing).putInt("reader.margin", margin).putBoolean("reader.justify", justify).putBoolean("reader.colours", colours).apply();
    }

    private static String oneOf(String value, String[] allowed, String otherwise) {
        for (String a : allowed) if (a.equals(value)) return a;
        return otherwise;
    }

    /** Paper, ink, quiet ink, rule, link, in that order. Every pair of ink on paper passes WCAG AA. */
    private String[] colours(Context c) {
        String t = theme;
        if ("system".equals(t)) {
            boolean night = (c.getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES;
            t = night ? "dark" : "light";
        }
        switch (t) {
            case "sepia": return new String[]{"#F4ECD8", "#43341F", "#6B5A41", "#D9CBAA", "#7A4A12"};
            case "dark": return new String[]{"#1B1730", "#E8E4F0", "#B4AEC6", "#3A3358", "#9FD8B8"};
            case "black": return new String[]{"#000000", "#D0D0D0", "#9A9A9A", "#2A2A2A", "#8FCBA8"};
            default: return new String[]{"#FBF7EF", "#1D1830", "#5A5470", "#DDD5C4", "#1F6B48"};
        }
    }

    int paper(Context c) {
        return Color.parseColor(colours(c)[0]);
    }

    private String family() {
        switch (font) {
            case "sans": return "sans-serif";
            case "mono": return "monospace";
            default: return "serif";
        }
    }

    private String css(Context c) {
        String[] k = colours(c);
        return "html{-webkit-text-size-adjust:none}"
                + "body{margin:0;background:" + k[0] + ";color:" + k[1] + ";font-family:" + family() + ";font-size:" + size + "px;font-weight:" + weight
                + ";line-height:" + spacing + ";overflow-wrap:anywhere}"
                + "header,section,nav,.end,.wait{max-width:40em;margin:0 auto;padding:0 " + margin + "px}"
                + "h1{font-size:1.45em;line-height:1.25;margin:1.3em 0 .25em}"
                + ".by{color:" + k[2] + ";margin:0 0 1.2em;font-size:.95em}"
                + "h2{font-size:1.15em;line-height:1.3;margin:2em 0 1em}"
                + "h3,h4,h5,h6{font-size:1em;margin:1.6em 0 .8em}"
                + ".text p{margin:0 0 1em;text-align:" + (justify ? "justify" : "start") + "}"
                + "strong,b{font-weight:bolder}"
                + "img{max-width:100%;height:auto;border-radius:4px}figure{margin:1em 0}figcaption{color:" + k[2] + ";font-size:.9em}"
                + ".embed a{display:block;padding:12px;border:1px solid " + k[3] + ";border-radius:10px;text-align:center;font-family:sans-serif}"
                + ".text [title]{text-decoration:underline dotted}.text [title]::after{content:\" (\" attr(title) \")\";color:" + k[2] + ";font-size:.85em}"
                + "mark{background:" + k[3] + ";color:inherit}"
                // The writer's own colours can be turned off: on a dark page, dark coloured text cannot be read.
                + (colours ? "" : ".text [style]{color:inherit!important;background-color:transparent!important}")
                + "a{color:" + k[4] + "}"
                + "blockquote{margin:1em 0;padding-left:1em;border-left:3px solid " + k[3] + "}"
                + "hr{border:0;border-top:1px solid " + k[3] + ";margin:2em 20%}"
                + "pre{white-space:pre-wrap}table{display:block;max-width:100%;overflow-x:auto;border-collapse:collapse}td,th{border:1px solid " + k[3] + ";padding:.3em .5em}"
                + ".ta-center{text-align:center!important}.ta-right{text-align:right!important}.ta-justify{text-align:justify!important}"
                + "details.note{border:1px solid " + k[3] + ";border-radius:10px;padding:0 .9em;margin:1em 0;font-size:.92em;color:" + k[2] + "}"
                + "details.note summary{font-family:sans-serif;font-weight:600;padding:.8em 0;min-height:24px}"
                + "nav a{display:block;text-align:center;padding:14px 12px;margin:12px 0;border:1px solid " + k[3]
                + ";border-radius:12px;text-decoration:none;font-family:sans-serif;font-weight:600;font-size:16px;line-height:1.3;color:" + k[1] + "}"
                + "nav.after{margin-top:2.5em}"
                + "nav a.next{background:#237A52;border-color:#237A52;color:#FFFFFF}"
                + ".end,.wait{color:" + k[2] + ";text-align:center;font-family:sans-serif;font-size:15px;line-height:1.4;padding-top:1.5em;padding-bottom:2.5em}"
                + ".wait{padding-top:35vh}";
    }

    private String shell(Context c, String body) {
        return "<!doctype html><html><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">"
                + "<meta name=\"referrer\" content=\"no-referrer\"><meta http-equiv=\"Content-Security-Policy\" content=\"default-src 'none'; img-src https:; style-src 'unsafe-inline'; form-action 'none'; base-uri 'none'\">"
                + "<style>" + css(c) + "</style></head><body>" + body + "</body></html>";
    }

    /** A page that only says something: "Loading the chapter…". */
    String notice(Context c, String words) {
        return shell(c, "<p class=\"wait\">" + TextUtils.htmlEncode(words) + "</p>");
    }

    /** How much of the foot of the page is not the chapter (the way on, and the last line), in CSS pixels. */
    static int foot(JSONObject chapter) {
        int links = (chapter.isNull("next") ? 0 : 1) + (chapter.isNull("prev") ? 0 : 1);
        return 110 + 78 * links;
    }

    /** The chapter the page reader handed over, laid out in the reader's colours and type. */
    String page(Context c, JSONObject chapter) {
        StringBuilder b = new StringBuilder();
        b.append("<header><h1>").append(TextUtils.htmlEncode(chapter.optString("title"))).append("</h1>");
        JSONArray authors = chapter.optJSONArray("authors");
        if (authors != null && authors.length() > 0) {
            StringBuilder names = new StringBuilder();
            for (int i = 0; i < authors.length(); i++) names.append(i > 0 ? ", " : "").append(authors.optString(i));
            b.append("<p class=\"by\">").append(TextUtils.htmlEncode(c.getString(R.string.reader_by, names.toString()))).append("</p>");
        }
        b.append("</header>");
        boolean prev = !chapter.isNull("prev");
        boolean next = !chapter.isNull("next");
        JSONArray parts = chapter.optJSONArray("parts");
        for (int i = 0; parts != null && i < parts.length(); i++) {
            JSONObject p = parts.optJSONObject(i);
            if (p == null) continue;
            b.append("<section>");
            if (!p.isNull("title")) b.append("<h2>").append(TextUtils.htmlEncode(p.optString("title"))).append("</h2>");
            notes(c, b, p.optJSONArray("before"));
            // Already made safe by the page reader: formatting only.
            b.append("<div class=\"text\">").append(p.optString("html")).append("</div>");
            notes(c, b, p.optJSONArray("after"));
            b.append("</section>");
        }
        b.append("<nav class=\"after\">");
        if (next) b.append("<a class=\"next\" href=\"").append(NEXT).append("\">").append(TextUtils.htmlEncode(c.getString(R.string.reader_next))).append("</a>");
        if (prev) b.append("<a href=\"").append(PREV).append("\">").append(TextUtils.htmlEncode(c.getString(R.string.reader_previous))).append("</a>");
        b.append("</nav>");
        String of = chapter.isNull("of") ? "?" : String.valueOf(chapter.optInt("of"));
        String last = next ? c.getString(R.string.reader_end_of, chapter.optInt("here"), of) : c.getString(R.string.reader_end_newest, chapter.optInt("here"), of);
        b.append("<p class=\"end\">").append(TextUtils.htmlEncode(last)).append("</p>");
        return shell(c, b.toString());
    }

    private static void notes(Context c, StringBuilder b, JSONArray notes) {
        for (int i = 0; notes != null && i < notes.length(); i++) {
            JSONObject n = notes.optJSONObject(i);
            if (n == null) continue;
            String label = "Summary".equals(n.optString("label")) ? c.getString(R.string.reader_note_summary) : c.getString(R.string.reader_note_notes);
            b.append("<details class=\"note\"><summary>").append(TextUtils.htmlEncode(label)).append("</summary>").append(n.optString("html")).append("</details>");
        }
    }
}
