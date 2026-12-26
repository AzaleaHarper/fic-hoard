package app.fichoard

import android.graphics.Bitmap
import android.net.http.SslError
import android.os.Message
import android.view.KeyEvent
import android.webkit.ClientCertRequest
import android.webkit.HttpAuthHandler
import android.webkit.RenderProcessGoneDetail
import android.webkit.SafeBrowsingResponse
import android.webkit.SslErrorHandler
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient

/**
 * Stands between a web view showing a fic site's page and what the app shows it with ([inner],
 * which is asked everything exactly as before), for three things that would otherwise be lost:
 *
 * - the page's own process died (the phone needed its memory, or the page brought it down).
 *   Nobody answering for that ends the whole app; here it is answered, and [died] is told, so
 *   that the reader closes and the app stays.
 * - whether somewhere the page asks to go is somewhere the reader pressed a link to go to
 *   ([asked], before [inner] is asked whether it may): a page cannot send the reader to a
 *   browser by itself.
 *
 * - how long a site that will not give the page, being asked too often, says to wait
 *   ([refused]): what shows the page passes on the refusal, and not that.
 *
 * And for one thing [inner] would otherwise undo. Asked whether a page may go on, it stops the
 * page and fetches the other one itself: a page that put another in its own place (a chapter
 * list that leads on to its chapter) is then left behind it, and Back returns to it, and it
 * leads on again. So a page going on to somewhere in [allowed] (the fic sites, as the app
 * names them: `https://archiveofourown.org`) is left to the web view, as if nobody stood here.
 * Everything else is still [inner]'s to stop.
 */
class SiteGuard(
    private val inner: WebViewClient,
    private val allowed: Set<String>,
    private val asked: (url: String, pressed: Boolean) -> Unit,
    private val refused: (url: String, after: String) -> Unit,
    private val died: () -> Unit,
) : WebViewClient() {
    override fun shouldOverrideUrlLoading(view: WebView?, request: WebResourceRequest?): Boolean {
        val url = request?.url
        if (request != null && url != null && request.isForMainFrame) {
            val to = if (url.userInfo == null) originOf(url.scheme, url.host, url.port) else null
            if (to != null && to in allowed) return false
            asked(url.toString(), request.hasGesture())
        }
        return inner.shouldOverrideUrlLoading(view, request)
    }

    companion object {
        /** What [headers] say of when to ask again, whichever way they write its name. */
        fun retryAfter(headers: Map<String, String>?): String? =
            headers?.entries?.firstOrNull { it.key.equals("Retry-After", ignoreCase = true) }?.value

        /**
         * Whose page an address is: `https://archiveofourown.org`, with the port only where it
         * is not the usual one ([port] is -1 where the address names none). Null: nobody's.
         */
        fun originOf(scheme: String?, host: String?, port: Int): String? {
            val by = scheme?.lowercase()
            if ((by != "https" && by != "http") || host.isNullOrEmpty()) return null
            val usual = if (by == "https") 443 else 80
            return "$by://${host.lowercase()}" + if (port == -1 || port == usual) "" else ":$port"
        }
    }

    override fun onRenderProcessGone(view: WebView?, detail: RenderProcessGoneDetail?): Boolean {
        died()
        return true
    }

    // Everything else is the business of what shows the page: handed on as it came.

    @Deprecated("Deprecated in the platform; handed on all the same.")
    @Suppress("DEPRECATION")
    override fun shouldOverrideUrlLoading(view: WebView?, url: String?): Boolean =
        inner.shouldOverrideUrlLoading(view, url)

    override fun onPageStarted(view: WebView?, url: String?, favicon: Bitmap?) =
        inner.onPageStarted(view, url, favicon)

    override fun onPageFinished(view: WebView?, url: String?) = inner.onPageFinished(view, url)

    override fun onLoadResource(view: WebView?, url: String?) = inner.onLoadResource(view, url)

    override fun onPageCommitVisible(view: WebView?, url: String?) = inner.onPageCommitVisible(view, url)

    @Deprecated("Deprecated in the platform; handed on all the same.")
    @Suppress("DEPRECATION")
    override fun shouldInterceptRequest(view: WebView?, url: String?): WebResourceResponse? =
        inner.shouldInterceptRequest(view, url)

    override fun shouldInterceptRequest(view: WebView?, request: WebResourceRequest?): WebResourceResponse? =
        inner.shouldInterceptRequest(view, request)

    @Deprecated("Deprecated in the platform; handed on all the same.")
    @Suppress("DEPRECATION")
    override fun onTooManyRedirects(view: WebView?, cancelMsg: Message?, continueMsg: Message?) =
        inner.onTooManyRedirects(view, cancelMsg, continueMsg)

    @Deprecated("Deprecated in the platform; handed on all the same.")
    @Suppress("DEPRECATION")
    override fun onReceivedError(view: WebView?, errorCode: Int, description: String?, failingUrl: String?) =
        inner.onReceivedError(view, errorCode, description, failingUrl)

    override fun onReceivedError(view: WebView?, request: WebResourceRequest?, error: WebResourceError?) =
        inner.onReceivedError(view, request, error)

    override fun onReceivedHttpError(
        view: WebView?,
        request: WebResourceRequest?,
        errorResponse: WebResourceResponse?,
    ) {
        if (request != null && request.isForMainFrame && errorResponse?.statusCode == 429) {
            retryAfter(errorResponse.responseHeaders)?.let { refused(request.url.toString(), it) }
        }
        inner.onReceivedHttpError(view, request, errorResponse)
    }

    override fun onFormResubmission(view: WebView?, dontResend: Message?, resend: Message?) =
        inner.onFormResubmission(view, dontResend, resend)

    override fun doUpdateVisitedHistory(view: WebView?, url: String?, isReload: Boolean) =
        inner.doUpdateVisitedHistory(view, url, isReload)

    override fun onReceivedSslError(view: WebView?, handler: SslErrorHandler?, error: SslError?) =
        inner.onReceivedSslError(view, handler, error)

    override fun onReceivedClientCertRequest(view: WebView?, request: ClientCertRequest?) =
        inner.onReceivedClientCertRequest(view, request)

    override fun onReceivedHttpAuthRequest(
        view: WebView?,
        handler: HttpAuthHandler?,
        host: String?,
        realm: String?,
    ) = inner.onReceivedHttpAuthRequest(view, handler, host, realm)

    override fun shouldOverrideKeyEvent(view: WebView?, event: KeyEvent?): Boolean =
        inner.shouldOverrideKeyEvent(view, event)

    override fun onUnhandledKeyEvent(view: WebView?, event: KeyEvent?) = inner.onUnhandledKeyEvent(view, event)

    override fun onScaleChanged(view: WebView?, oldScale: Float, newScale: Float) =
        inner.onScaleChanged(view, oldScale, newScale)

    override fun onReceivedLoginRequest(view: WebView?, realm: String?, account: String?, args: String?) =
        inner.onReceivedLoginRequest(view, realm, account, args)

    override fun onSafeBrowsingHit(
        view: WebView?,
        request: WebResourceRequest?,
        threatType: Int,
        callback: SafeBrowsingResponse?,
    ) = inner.onSafeBrowsingHit(view, request, threatType, callback)
}
