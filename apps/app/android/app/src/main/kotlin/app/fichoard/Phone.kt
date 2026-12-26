package app.fichoard

import android.content.Context
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** What the app asks of the phone that needs no screen: the same while it is open and in a check. */
object Phone {
    /** Answers [call], if it is one of these. False: it is not. */
    fun answers(context: Context, call: MethodCall, result: MethodChannel.Result): Boolean {
        when (call.method) {
            // The app's own folder on the phone, which nothing else can read: where downloaded
            // fics are kept.
            "home" -> result.success(context.filesDir.absolutePath)
            // Whether the phone is on a connection that reaches the sites (see Connection).
            "online" -> {
                val now = connectionNow(context)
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
                val now = connectionNow(context)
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
            else -> return false
        }
        return true
    }

    private fun connectionNow(context: Context): NetworkCapabilities? {
        val connections = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        return connections.getNetworkCapabilities(connections.activeNetwork)
    }
}
