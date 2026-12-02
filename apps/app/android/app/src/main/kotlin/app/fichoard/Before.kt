package app.fichoard

/**
 * What the app before this one kept on the phone. It was the same app to Android (the same
 * name, signed with the same key) written differently, so what it kept is still here when this
 * one arrives as its update.
 */
object Before {
    /** The file it kept its settings in. */
    const val FILE = "fichoard"

    private val names = setOf("server", "session")

    /**
     * What of [all] it kept is handed to the app: the server, the sign-in, and the reader
     * view's settings, each as the plain value it was kept as.
     */
    fun kept(all: Map<String, *>): Map<String, Any> {
        val out = HashMap<String, Any>()
        for ((name, value) in all) {
            if (name !in names && !name.startsWith("reader.")) continue
            if (value is String || value is Int || value is Boolean) out[name] = value
        }
        return out
    }
}
