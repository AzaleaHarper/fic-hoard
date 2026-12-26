package app.fichoard

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class NewsTest {
    private val fics = arrayOf("ao3:1", "ffn:2")

    @Test
    fun aPressedNotificationHasItsFics() {
        assertEquals(listOf("ao3:1", "ffn:2"), News.ficsOf(News.ACTION, fics, again = false))
    }

    @Test
    fun anythingElseThatOpensTheAppHasNone() {
        assertNull(News.ficsOf("android.intent.action.MAIN", fics, again = false))
        assertNull(News.ficsOf(null, fics, again = false))
        assertNull(News.ficsOf(News.ACTION, null, again = false))
    }

    @Test
    fun anOldPressDeliveredAgainIsNotOne() {
        assertNull(News.ficsOf(News.ACTION, fics, again = true))
    }

    @Test
    fun aCheckIsMadeAgainSoonUnlessItWasDoneOrNobodyIsSignedIn() {
        assertFalse(Checks.again("done"))
        assertFalse(Checks.again("signedOut"))
        assertTrue(Checks.again("more"))
        assertTrue(Checks.again("cut"))
        assertTrue(Checks.again(null))
    }
}
