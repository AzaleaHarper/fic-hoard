package app.fichoard

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * The app is drawn by Flutter. What is here is the little that only Android can do for it:
 * taking what another app shares to it, taking a link the reader opens with it, opening a page in
 * the phone's browser, saving a file where the reader chooses, handing over what the app
 * before this one kept, standing guard over a fic site's page (see [SiteGuard]), and having the
 * phone check for new chapters while the app is closed (see [Checks]).
 */
class MainActivity : FlutterActivity() {
    /** What was shared and the app has not taken yet. */
    private var shared: String? = null
    private var shares: MethodChannel? = null

    /** A link opened with the app that it has not taken yet. */
    private var opened: String? = null
    private var opens: MethodChannel? = null

    /** The fics of a pressed notification that the app has not taken yet. */
    private var tapped: List<String>? = null
    private var checks: MethodChannel? = null

    /** Who is to be told whether the reader lets the app notify them. */
    private var asking: MethodChannel.Result? = null

    /** A save the reader is being asked about: what to write, and who to tell. */
    private var saving: MethodChannel.Result? = null
    private var toSave: ByteArray? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        val again = savedInstanceState != null ||
            (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) != 0
        shared = take(intent, again)
        opened = link(intent, again)
        tapped = tapped(intent, again)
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

        // What the app asks about the web views that show the fic sites' pages (Sites.kt).
        guardSites(flutterEngine)

        // The checks for new chapters made while the app is closed (Checks.kt): what the app asks
        // about them, and the fics of a pressed notification ("take", "tapped").
        checks = MethodChannel(messenger, Checks.CHANNEL).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "take" -> {
                        result.success(tapped)
                        tapped = null
                    }
                    "askToNotify" -> askToNotify(result)
                    "settings" -> {
                        startActivity(
                            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName),
                        )
                        result.success(null)
                    }
                    else -> if (!Checks.answers(applicationContext, call, result)) result.notImplemented()
                }
            }
            Checks.appOpened(channel)
        }

        MethodChannel(messenger, "app.fichoard/files").setMethodCallHandler { call, result ->
            when (call.method) {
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
                else -> if (!Phone.answers(applicationContext, call, result)) result.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        checks?.let { Checks.appClosed(it) }
        checks = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    /** Has the phone ask the reader whether the app may notify them, where it asks at all. */
    private fun askToNotify(result: MethodChannel.Result) {
        val granted = Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
        if (granted || asking != null) {
            result.success(News.allowed(this))
            return
        }
        asking = result
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), NOTIFY)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != NOTIFY) return
        // (As the phone has it now, whatever was pressed: an answer can come empty.)
        asking?.success(News.allowed(this))
        asking = null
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
        tapped(intent, again = false)?.let {
            tapped = it
            checks?.invokeMethod("tapped", null)
        }
    }

    /** The fics of the notification [intent] is a press of, taken out of it. */
    private fun tapped(intent: Intent?, again: Boolean): List<String>? {
        if (intent == null) return null
        val fics = News.ficsOf(intent.action, intent.getStringArrayExtra(News.FICS), again)
        intent.removeExtra(News.FICS)
        return fics
    }

    /** The link [intent] opens with the app, taken out of it: a link is opened once. */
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
        const val NOTIFY = 4102
    }
}
