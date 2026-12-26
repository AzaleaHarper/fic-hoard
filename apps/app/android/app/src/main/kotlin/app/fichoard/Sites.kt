package app.fichoard

import android.webkit.WebView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.webviewflutter.WebViewFlutterAndroidExternalApi

/**
 * What the app asks about the web views of [engine], which show the fic sites' pages.
 *
 * "guard": stands a [SiteGuard] over the web view of that number ("allowed": whose pages its
 * page may go on to by itself), which then says here when its page's process has died ("died")
 * and, each time its page asks to go somewhere, whether the reader pressed a link for it
 * ("asked"); and how long a site that would not give the page says to wait ("wait").
 *
 * "webView": the part of the phone that shows a web page inside an app, as the phone's store
 * knows it, and its version as the phone gives it ("124.0.6367.123"). It is updated apart from
 * Android, and a phone can have an old one.
 */
fun guardSites(engine: FlutterEngine) {
    MethodChannel(engine.dartExecutor.binaryMessenger, "app.fichoard/site").also { channel ->
        channel.setMethodCallHandler { call, result ->
            if (call.method == "webView") {
                val part = WebView.getCurrentWebViewPackage()
                result.success(part?.let { mapOf("package" to it.packageName, "version" to it.versionName) })
                return@setMethodCallHandler
            }
            val number = call.argument<Number>("view")?.toLong()
            @Suppress("DEPRECATION") // (the other way to ask needs a plugin's binding: an app has none)
            val view = number?.let { WebViewFlutterAndroidExternalApi.getWebView(engine, it) }
            when {
                call.method != "guard" -> result.notImplemented()
                view == null -> result.success(false)
                else -> {
                    val shows = view.webViewClient
                    if (shows !is SiteGuard) {
                        view.webViewClient = SiteGuard(
                            inner = shows,
                            allowed = call.argument<List<String>>("allowed").orEmpty().toSet(),
                            asked = { url, pressed ->
                                channel.invokeMethod("asked", mapOf("view" to number, "url" to url, "pressed" to pressed))
                            },
                            refused = { url, after ->
                                channel.invokeMethod("wait", mapOf("view" to number, "url" to url, "after" to after))
                            },
                            died = { channel.invokeMethod("died", mapOf("view" to number)) },
                        )
                    }
                    result.success(true)
                }
            }
        }
    }
}
