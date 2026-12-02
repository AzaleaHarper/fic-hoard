package app.fichoard

/** What another app shared to this one with "Share". */
object Shared {
    const val SEND = "android.intent.action.SEND"

    /**
     * The text of a share, or null when there is nothing to take: it is not a share, not of
     * text, says nothing, or is an old one being delivered [again] (the app rebuilt by the
     * system, or reopened from the list of recent apps: what was shared the first time is not
     * shared a second time).
     */
    fun textOf(action: String?, type: String?, text: String?, again: Boolean): String? {
        if (again || action != SEND) return null
        if (type != null && !type.startsWith("text/")) return null
        return text?.trim()?.ifEmpty { null }
    }
}
