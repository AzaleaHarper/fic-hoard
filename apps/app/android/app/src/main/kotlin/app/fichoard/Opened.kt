package app.fichoard

/** A link the reader chose to open with this app, instead of with a browser. */
object Opened {
    const val VIEW = "android.intent.action.VIEW"

    /**
     * The address of an opened link, or null when there is nothing to take: no link is being
     * opened, it is not a protected web address, or it is an old one being delivered [again]
     * (the app rebuilt by the system, or reopened from the list of recent apps).
     *
     * Whether it is a page of a fic site is for the app to say: it has the one list of them.
     */
    fun linkOf(action: String?, address: String?, again: Boolean): String? {
        if (again || action != VIEW) return null
        val link = address?.trim() ?: return null
        return if (forBrowser(link) && link.startsWith("https://")) link else null
    }

    /** True for an address a browser can be given: a web page's, and nothing else. */
    fun forBrowser(address: String?): Boolean {
        if (address == null) return false
        val rest = when {
            address.startsWith("https://") -> address.substring(8)
            address.startsWith("http://") -> address.substring(7)
            else -> return false
        }
        return rest.isNotEmpty() && rest[0] != '/' && rest.none { it.isWhitespace() }
    }
}
