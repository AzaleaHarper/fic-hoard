package app.fichoard

/**
 * Whether the phone's connection can reach the fic sites, from what Android says of it.
 *
 * A network that only claims the internet is not enough: a hotel Wi-Fi behind its sign-in page
 * (a captive portal), or a home Wi-Fi whose line is down, claims it too. Android checks each
 * network for itself ("validated"). A VPN (Tailscale, Mullvad) is taken at its word: whether it
 * carries the check over from the network under it differs between versions of Android, and an
 * app that thought itself always offline would never read a fic on its site.
 */
object Connection {
    fun online(internet: Boolean, validated: Boolean, captivePortal: Boolean, vpn: Boolean): Boolean =
        internet && !captivePortal && (validated || vpn)

    /** On a connection that costs nothing to use (Wi-Fi, as a rule), and that reaches the sites. */
    fun unmetered(internet: Boolean, validated: Boolean, captivePortal: Boolean, vpn: Boolean, notMetered: Boolean): Boolean =
        notMetered && online(internet, validated, captivePortal, vpn)
}
