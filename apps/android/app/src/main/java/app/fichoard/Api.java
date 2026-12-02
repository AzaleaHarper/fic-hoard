package app.fichoard;

import org.json.JSONException;
import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;

/** The few calls the reader makes to the reader's own Fic Hoard server. Never on the main thread. */
final class Api {
    /** The server answered, but not with what was asked for. */
    static final class Refused extends Exception {
        final int status;

        Refused(int status, String message) {
            super(message);
            this.status = status;
        }
    }

    private final String server;
    private final String token;

    Api(String server, String token) {
        this.server = server;
        this.token = token;
    }

    JSONObject call(String method, String path, JSONObject body) throws IOException, Refused {
        HttpURLConnection c = (HttpURLConnection) new URL(server + "/v1" + path).openConnection();
        try {
            c.setRequestMethod(method);
            c.setConnectTimeout(15_000);
            c.setReadTimeout(20_000);
            c.setInstanceFollowRedirects(false);
            c.setRequestProperty("Authorization", "Bearer " + token);
            c.setRequestProperty("Accept", "application/json");
            if (body != null) {
                byte[] bytes = body.toString().getBytes(StandardCharsets.UTF_8);
                c.setDoOutput(true);
                c.setRequestProperty("Content-Type", "application/json");
                c.setFixedLengthStreamingMode(bytes.length);
                try (OutputStream out = c.getOutputStream()) {
                    out.write(bytes);
                }
            }
            int status = c.getResponseCode();
            // Sent elsewhere (a sign-in page in front of the server, an address that has moved): not an answer.
            if (status >= 300 && status < 400) throw new Refused(status, "The server sent the app to another address (" + status + ").");
            String text = read(status >= 400 ? c.getErrorStream() : c.getInputStream());
            JSONObject json;
            try {
                json = text.isEmpty() ? new JSONObject() : new JSONObject(text);
            } catch (JSONException e) {
                // A page that is not the server's own answer (a proxy's, a hotspot's) is not "done".
                if (status < 400) throw new IOException("not an answer from a Fic Hoard server");
                json = new JSONObject();
            }
            if (status >= 400) {
                JSONObject error = json.optJSONObject("error");
                String fallback = "The server answered " + status + ".";
                throw new Refused(status, error == null ? fallback : error.optString("message", fallback));
            }
            return json;
        } finally {
            c.disconnect();
        }
    }

    private static String read(InputStream in) throws IOException {
        if (in == null) return "";
        try (InputStream stream = in; ByteArrayOutputStream out = new ByteArrayOutputStream()) {
            byte[] buf = new byte[8192];
            for (int n; (n = stream.read(buf)) > 0 && out.size() < 4_000_000; ) out.write(buf, 0, n);
            return new String(out.toByteArray(), StandardCharsets.UTF_8);
        }
    }
}
