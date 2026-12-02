package app.fichoard

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class SharedTest {
    private val link = "https://archiveofourown.org/works/1234567"

    @Test
    fun aSharedLinkIsTaken() {
        assertEquals(link, Shared.textOf(Shared.SEND, "text/plain", link, again = false))
    }

    @Test
    fun whatABrowserSaysAroundTheLinkComesWithIt() {
        val said = "The Long Way Round - Chapter 1 $link"
        assertEquals(said, Shared.textOf(Shared.SEND, "text/plain", "  $said\n", again = false))
    }

    @Test
    fun aShareThatDoesNotSayItsKindIsStillAShare() {
        assertEquals(link, Shared.textOf(Shared.SEND, null, link, again = false))
    }

    @Test
    fun openingTheAppIsNotAShare() {
        assertNull(Shared.textOf("android.intent.action.MAIN", null, null, again = false))
        assertNull(Shared.textOf("android.intent.action.MAIN", "text/plain", link, again = false))
        assertNull(Shared.textOf(null, null, link, again = false))
    }

    @Test
    fun aShareOfSomethingThatIsNotTextIsNotTaken() {
        assertNull(Shared.textOf(Shared.SEND, "image/png", link, again = false))
    }

    @Test
    fun aShareThatSaysNothingIsNotTaken() {
        assertNull(Shared.textOf(Shared.SEND, "text/plain", null, again = false))
        assertNull(Shared.textOf(Shared.SEND, "text/plain", "  \n ", again = false))
    }

    @Test
    fun anOldShareDeliveredAgainIsNotSharedASecondTime() {
        assertNull(Shared.textOf(Shared.SEND, "text/plain", link, again = true))
    }
}
