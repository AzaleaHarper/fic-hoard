package app.fichoard

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class OpenedTest {
    private val link = "https://archiveofourown.org/works/1234567/chapters/40#workskin"

    @Test
    fun aLinkOpenedWithTheAppIsTaken() {
        assertEquals(link, Opened.linkOf(Opened.VIEW, link, again = false))
        assertEquals(link, Opened.linkOf(Opened.VIEW, "  $link\n", again = false))
    }

    @Test
    fun openingTheAppIsNotALink() {
        assertNull(Opened.linkOf("android.intent.action.MAIN", null, again = false))
        assertNull(Opened.linkOf("android.intent.action.MAIN", link, again = false))
        assertNull(Opened.linkOf(Shared.SEND, link, again = false))
        assertNull(Opened.linkOf(null, link, again = false))
        assertNull(Opened.linkOf(Opened.VIEW, null, again = false))
    }

    @Test
    fun aLinkIsOpenedOnceNotAgainWhenTheAppIsRebuilt() {
        assertNull(Opened.linkOf(Opened.VIEW, link, again = true))
    }

    @Test
    fun onlyAProtectedWebAddressIsTaken() {
        for (other in listOf(
            "http://archiveofourown.org/works/1",
            "content://app.other/secret",
            "file:///data/data/app.fichoard/shared_prefs/x.xml",
            "intent://scan/#Intent;scheme=zxing;end",
            "javascript:alert(1)",
            "https://",
            "https:///works/1",
            "",
        )) {
            assertNull(other, Opened.linkOf(Opened.VIEW, other, again = false))
        }
    }

    @Test
    fun aBrowserIsGivenWebPagesAndNothingElse() {
        assertTrue(Opened.forBrowser(link))
        assertTrue(Opened.forBrowser("http://www.fanfiction.net/s/555/2/"))
        for (other in listOf(
            null,
            "",
            "intent://scan/#Intent;scheme=zxing;end",
            "file:///sdcard/notes.txt",
            "content://app.other/secret",
            "javascript:alert(1)",
            "https://",
            "https://archiveofourown.org/works/1 --flag",
            "market://details?id=app.other",
        )) {
            assertFalse(other, Opened.forBrowser(other))
        }
    }
}
