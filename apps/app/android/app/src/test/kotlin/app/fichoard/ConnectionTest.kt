package app.fichoard

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ConnectionTest {
    @Test
    fun aConnectionAndroidHasCheckedReachesTheSites() {
        assertTrue(Connection.online(internet = true, validated = true, captivePortal = false, vpn = false))
    }

    @Test
    fun aWiFiBehindItsSignInPageOrWithItsLineDownDoesNot() {
        // A hotel's Wi-Fi, not signed in to.
        assertFalse(Connection.online(internet = true, validated = false, captivePortal = true, vpn = false))
        // A home Wi-Fi whose line is down: it claims the internet, and Android found none.
        assertFalse(Connection.online(internet = true, validated = false, captivePortal = false, vpn = false))
        assertFalse(Connection.online(internet = false, validated = false, captivePortal = false, vpn = false))
    }

    @Test
    fun aVpnIsTakenAtItsWord() {
        assertTrue(Connection.online(internet = true, validated = false, captivePortal = false, vpn = true))
        assertFalse(Connection.online(internet = false, validated = false, captivePortal = false, vpn = true))
    }

    @Test
    fun aFreeConnectionMustReachTheSitesToo() {
        assertTrue(Connection.unmetered(internet = true, validated = true, captivePortal = false, vpn = false, notMetered = true))
        assertFalse(Connection.unmetered(internet = true, validated = false, captivePortal = true, vpn = false, notMetered = true))
        assertFalse(Connection.unmetered(internet = true, validated = true, captivePortal = false, vpn = false, notMetered = false))
    }
}
