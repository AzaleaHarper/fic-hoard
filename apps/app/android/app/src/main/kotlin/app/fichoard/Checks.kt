package app.fichoard

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * A check of the reader's fics, which Android runs when it chooses to (its own "job scheduler"),
 * with nothing of the app on screen, and with the app not running at all.
 *
 * The check itself is the app's own Dart code (`checkWhileClosed` in `lib/main.dart`), started
 * here without a screen. While the app is open its own running code makes the check instead: two
 * of them side by side would each keep their own pace with a site, and ask it twice as often.
 * Opening the app during a check ends that check for the same reason; it is made again later.
 */
class Checks : JobService() {
    private val main = Handler(Looper.getMainLooper())
    private var params: JobParameters? = null
    private var engine: FlutterEngine? = null

    override fun onStartJob(params: JobParameters): Boolean {
        this.params = params
        running = this
        // (Not inside this call: the phone gives it a few seconds to answer, and starting the
        // app's code can take longer than that on a slow phone.)
        main.post { if (this.params === params) start(params) }
        // (True: the work goes on after this returns, until `jobFinished`.)
        return true
    }

    private fun start(params: JobParameters) {
        val open = app
        if (open != null) {
            open.invokeMethod(
                "check",
                null,
                object : MethodChannel.Result {
                    override fun success(result: Any?) = ended(params, result as? String)
                    override fun error(code: String, message: String?, details: Any?) = ended(params, null)
                    // (The app is open and not in anybody's hoard: still starting, or at its door.)
                    override fun notImplemented() = ended(params, null)
                },
            )
            return
        }
        val engine = FlutterEngine(applicationContext)
        this.engine = engine
        val messenger = engine.dartExecutor.binaryMessenger
        guardSites(engine)
        MethodChannel(messenger, "app.fichoard/files").setMethodCallHandler { call, result ->
            if (!Phone.answers(applicationContext, call, result)) result.notImplemented()
        }
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when {
                call.method == "ended" -> {
                    result.success(null)
                    // (Put away after the answer has gone, not from inside what it is being told.)
                    main.post { ended(params, call.arguments as? String) }
                }
                !answers(applicationContext, call, result) -> result.notImplemented()
            }
        }
        engine.dartExecutor.executeDartEntrypoint(
            DartExecutor.DartEntrypoint(
                FlutterInjector.instance().flutterLoader().findAppBundlePath(),
                "checkWhileClosed",
            ),
        )
    }

    private fun ended(params: JobParameters, how: String?) {
        if (this.params !== params) return
        Log.i(TAG, "a check ended: " + (how ?: "not made"))
        away()
        jobFinished(params, again(how))
    }

    /** The phone takes the time back before the check has ended. True: it is to be made again. */
    override fun onStopJob(params: JobParameters): Boolean {
        Log.i(TAG, "the phone stops a check")
        if (engine == null) app?.invokeMethod("cut", null)
        away()
        return true
    }

    private fun away() {
        params = null
        engine?.destroy()
        engine = null
        if (running === this) running = null
    }

    companion object {
        const val CHANNEL = "app.fichoard/checks"
        private const val TAG = "FicHoardChecks"

        /** What the phone knows this work by, among the app's. */
        const val JOB = 1

        private const val FILE = "check-job"
        private const val MOBILE = "mobile"
        private const val HOUR = 60 * 60 * 1000L

        /**
         * Twice a day, so that a day whose one moment came without a connection is not a day
         * without a check. (Which fics are asked for is the check's own rule: each about daily.)
         */
        private const val EVERY = 12 * HOUR

        /** How long after a check that was cut off it is made again; longer each time. */
        private const val SOON = HOUR / 2

        private var running: Checks? = null

        /** The open app's way to be told things. Null while it is not open. */
        private var app: MethodChannel? = null

        /** Whether a check that ended so is to be made again soon. */
        fun again(how: String?): Boolean = how != "done" && how != "signedOut"

        /** The app has opened, and is told of checks through [channel]. */
        fun appOpened(channel: MethodChannel) {
            app = channel
            val going = running ?: return
            val params = going.params ?: return
            if (going.engine == null) return
            going.away()
            going.jobFinished(params, true)
        }

        /** The app that listened to [channel] is gone (and no other has opened since). */
        fun appClosed(channel: MethodChannel) {
            if (app !== channel) return
            app = null
            val going = running ?: return
            val params = going.params ?: return
            if (going.engine != null) return
            // (It was making the check, and took it with it.)
            going.away()
            going.jobFinished(params, true)
        }

        /** What the app asks about its checks that needs no screen. False: [call] is none of it. */
        fun answers(context: Context, call: MethodCall, result: MethodChannel.Result): Boolean {
            when (call.method) {
                "keep" -> {
                    keep(context, call.argument<Boolean>("mobile") == true)
                    result.success(null)
                }
                "stop" -> {
                    stop(context)
                    result.success(null)
                }
                "mayNotify" -> result.success(News.allowed(context))
                "told" -> result.success(News.told(context))
                "remember" -> {
                    // (Where the open app and a check both have something to keep, neither undoes
                    // what the other kept since it looked.)
                    if (News.told(context) == call.argument<String>("after")) {
                        News.remember(context, call.argument<String>("told")!!)
                    }
                    result.success(null)
                }
                "tell" -> {
                    News.tell(
                        context,
                        title = call.argument<String>("title")!!,
                        lines = call.argument<List<String>>("lines")!!,
                        fics = call.argument<List<String>>("fics")!!,
                        told = call.argument<String>("told")!!,
                    )
                    result.success(null)
                }
                else -> return false
            }
            return true
        }

        private fun keep(context: Context, mobile: Boolean) {
            val jobs = context.getSystemService(JobScheduler::class.java)
            val asked = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)
            // (Asked again, the phone would begin its half-day anew: someone who opens the app
            // often would never be checked for.)
            if (jobs.getPendingJob(JOB) != null && asked.contains(MOBILE) && asked.getBoolean(MOBILE, false) == mobile) return
            val took = jobs.schedule(
                JobInfo.Builder(JOB, ComponentName(context, Checks::class.java))
                    .setRequiredNetworkType(if (mobile) JobInfo.NETWORK_TYPE_ANY else JobInfo.NETWORK_TYPE_UNMETERED)
                    .setPeriodic(EVERY)
                    .setBackoffCriteria(SOON, JobInfo.BACKOFF_POLICY_EXPONENTIAL)
                    .setPersisted(true)
                    .build(),
            )
            if (took == JobScheduler.RESULT_SUCCESS) asked.edit().putBoolean(MOBILE, mobile).apply()
        }

        private fun stop(context: Context) {
            context.getSystemService(JobScheduler::class.java).cancel(JOB)
            context.getSharedPreferences(FILE, Context.MODE_PRIVATE).edit().clear().apply()
            News.forget(context)
        }
    }
}
