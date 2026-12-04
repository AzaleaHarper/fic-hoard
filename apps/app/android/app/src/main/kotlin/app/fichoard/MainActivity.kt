package app.fichoard

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import android.os.Bundle
import android.webkit.WebView
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugins.webviewflutter.WebViewFlutterAndroidExternalApi

/**
 * The app is drawn by Flutter. What is here is the little that only Android can do for it:
 * taking what another app shares to it, taking a link the reader opens with it, opening a page in
 * the phone's browser, saving a file where the reader chooses, handing over what the app
 * before this one kept, and standing guard over a fic site's page (see [SiteGuard]).
 */
class MainActivity : FlutterActivity() {
    /** What was shared and the app has not taken yet. */
    private var shared: String? = null
    private var shares: MethodChannel? = null

    /** A link opened with the app that it has not taken yet. */
    private var opened: String? = null
    private var opens: MethodChannel? = null

    /** A save the reader is being asked about: what to write, and who to tell. */
    private var saving: MethodChannel.Result? = null
    private var toSave: ByteArray? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        val again = savedInstanceState != null ||
            (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) != 0
        shared = take(intent, again)
        opened = link(intent, again)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        // The app asks ("take") when it starts and each time it is told ("shared") that there
        // is something: what was shared is kept here until it has been taken, so nothing is
        // lost if it arrives before the app is listening, and nothing is given twice.
        shares = MethodChannel(messenger, "app.fichoard/share").also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method == "take") {
                    result.success(shared)
                    shared = null
                } else {
                    result.notImplemented()
                }
            }
        }

        // The same for a link opened with the app ("take", "opened"); "browser" opens a page in
        // the phone's browser; and "away" puts the app behind the one a link was opened from.
        opens = MethodChannel(messenger, "app.fichoard/open").also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "take" -> {
                        result.success(opened)
                        opened = null
                    }
                    "browser" -> result.success(openInBrowser(call.argument<String>("url")))
                    // Behind the app the link was opened from: the reader is back where they were.
                    "away" -> result.success(moveTaskToBack(true))
                    else -> result.notImplemented()
                }
            }
        }

        // What the app before this one kept: handed to the app when it asks ("take"), and
        // removed when it says it has it ("forget").
        MethodChannel(messenger, "app.fichoard/before").setMethodCallHandler { call, result ->
            val before = getSharedPreferences(Before.FILE, MODE_PRIVATE)
            when (call.method) {
                "take" -> result.success(Before.kept(before.all))
                "forget" -> {
                    before.edit().clear().apply()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        // "guard": stands a [SiteGuard] over the web view of that number ("allowed": whose pages
        // its page may go on to by itself), which then says here
        // when its page's process has died ("died") and, each time its page asks to go somewhere,
        // whether the reader pressed a link for it ("asked").
        // "webView": the part of the phone that shows a web page inside an app, as the phone's
        // store knows it, and its version as the phone gives it ("124.0.6367.123"). It is updated
        // apart from Android, and a phone can have an old one.
        MethodChannel(messenger, "app.fichoard/site").also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method == "webView") {
                    val part = WebView.getCurrentWebViewPackage()
                    result.success(part?.let { mapOf("package" to it.packageName, "version" to it.versionName) })
                    return@setMethodCallHandler
                }
                val number = call.argument<Number>("view")?.toLong()
                @Suppress("DEPRECATION") // (the other way to ask needs a plugin's binding: an app has none)
                val view = number?.let { WebViewFlutterAndroidExternalApi.getWebView(flutterEngine, it) }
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
                                died = { channel.invokeMethod("died", mapOf("view" to number)) },
                            )
                        }
                        result.success(true)
                    }
                }
            }
        }

        MethodChannel(messenger, "app.fichoard/files").setMethodCallHandler { call, result ->
            when (call.method) {
                // The app's own folder on the phone, which nothing else can read: where downloaded
                // fics are kept.
                "home" -> result.success(filesDir.absolutePath)
                // Whether the phone is on a connection that reaches the sites (see Connection).
                "online" -> {
                    val now = connectionNow()
                    result.success(
                        now != null && Connection.online(
                            internet = now.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET),
                            validated = now.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED),
                            captivePortal = now.hasCapability(NetworkCapabilities.NET_CAPABILITY_CAPTIVE_PORTAL),
                            vpn = now.hasTransport(NetworkCapabilities.TRANSPORT_VPN),
                        ),
                    )
                }
                // Whether it is also one that costs nothing to use (Wi-Fi, as a rule).
                "unmetered" -> {
                    val now = connectionNow()
                    result.success(
                        now != null && Connection.unmetered(
                            internet = now.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET),
                            validated = now.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED),
                            captivePortal = now.hasCapability(NetworkCapabilities.NET_CAPABILITY_CAPTIVE_PORTAL),
                            vpn = now.hasTransport(NetworkCapabilities.TRANSPORT_VPN),
                            notMetered = now.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED),
                        ),
                    )
                }
                "save" -> {
                    val name = call.argument<String>("name")
                    val text = call.argument<String>("text")
                    val bytes = call.argument<ByteArray>("bytes")
                    when {
                        name == null || (text == null && bytes == null) -> result.error("bad_request", "a name, and text or bytes, are needed", null)
                        saving != null -> result.error("busy", "another file is being saved", null)
                        else -> {
                            saving = result
                            toSave = bytes ?: text!!.toByteArray(Charsets.UTF_8)
                            // Android's own "save to" screen: the reader chooses where, and under what name.
                            startActivityForResult(
                                Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                                    addCategory(Intent.CATEGORY_OPENABLE)
                                    type = call.argument<String>("type") ?: "application/json"
                                    putExtra(Intent.EXTRA_TITLE, name)
                                },
                                SAVE,
                            )
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        take(intent, again = false)?.let {
            shared = it
            shares?.invokeMethod("shared", null)
        }
        link(intent, again = false)?.let {
            opened = it
            opens?.invokeMethod("opened", null)
        }
    }

    /** The link [intent] opens with the app, taken out of it: a link is opened once. */
    private fun connectionNow(): NetworkCapabilities? {
        val connections = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        return connections.getNetworkCapabilities(connections.activeNetwork)
    }

    private fun link(intent: Intent?, again: Boolean): String? {
        if (intent == null) return null
        val address = Opened.linkOf(intent.action, intent.dataString, again)
        if (address != null) intent.data = null
        return address
    }

    /**
     * Opens [address] in the phone's browser, and not in this app even where the reader has set
     * it to open such links. False: no browser took it.
     */
    private fun openInBrowser(address: String?): Boolean {
        if (address == null || !Opened.forBrowser(address)) return false
        val view = Intent(Intent.ACTION_VIEW, Uri.parse(address)).addCategory(Intent.CATEGORY_BROWSABLE)
        val probe = Intent(Intent.ACTION_VIEW, Uri.parse("https://example.com/")).addCategory(Intent.CATEGORY_BROWSABLE)
        val browser = packageManager.resolveActivity(probe, 0)?.activityInfo?.packageName
        if (browser != null && browser != packageName && browser != "android") view.setPackage(browser)
        return try {
            startActivity(view)
            true
        } catch (e: ActivityNotFoundException) {
            false
        }
    }

    /** The text [intent] shares, taken out of it: a share is used once. */
    private fun take(intent: Intent?, again: Boolean): String? {
        if (intent == null) return null
        val text = Shared.textOf(intent.action, intent.type, intent.getStringExtra(Intent.EXTRA_TEXT), again)
        intent.removeExtra(Intent.EXTRA_TEXT)
        return text
    }

    @Deprecated("Deprecated in the platform; FlutterActivity still delivers results here.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != SAVE) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val result = saving
        val bytes = toSave
        saving = null
        toSave = null
        if (result == null || bytes == null) return
        val where = data?.data
        if (resultCode != RESULT_OK || where == null) {
            // The reader closed the screen without choosing.
            result.success(false)
            return
        }
        // Not on the thread that draws: a hoard of years is a large file.
        Thread {
            val failure = try {
                val out = contentResolver.openOutputStream(where, "wt")
                    ?: throw java.io.IOException("the place chosen cannot be written to")
                out.use { it.write(bytes) }
                null
            } catch (e: Exception) {
                e
            }
            runOnUiThread {
                if (failure == null) result.success(true) else result.error("not_saved", failure.message, null)
            }
        }.start()
    }

    private companion object {
        const val SAVE = 4101
    }
}
