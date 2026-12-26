package app.fichoard

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class SiteGuardTest {
    @Test
    fun whosePageAnAddressIsIsItsSchemeAndHost() {
        assertEquals("https://archiveofourown.org", SiteGuard.originOf("https", "archiveofourown.org", -1))
        assertEquals("https://archiveofourown.org", SiteGuard.originOf("HTTPS", "ArchiveOfOurOwn.org", 443))
        assertEquals("http://10.0.2.2:8790", SiteGuard.originOf("http", "10.0.2.2", 8790))
        assertEquals("http://example.org", SiteGuard.originOf("http", "example.org", 80))
    }

    @Test
    fun anotherPortIsSomebodyElse() {
        assertEquals("https://archiveofourown.org:8443", SiteGuard.originOf("https", "archiveofourown.org", 8443))
        assertEquals("https://archiveofourown.org:80", SiteGuard.originOf("https", "archiveofourown.org", 80))
    }

    @Test
    fun whatIsNotAPageOnTheWebIsNobodys() {
        assertNull(SiteGuard.originOf("intent", "scan", -1))
        assertNull(SiteGuard.originOf("javascript", null, -1))
        assertNull(SiteGuard.originOf("file", "", -1))
        assertNull(SiteGuard.originOf(null, "archiveofourown.org", -1))
        assertNull(SiteGuard.originOf("https", null, -1))
        assertNull(SiteGuard.originOf("https", "", -1))
    }

    @Test
    fun whenToAskAgainIsReadHoweverItsNameIsWritten() {
        assertEquals("120", SiteGuard.retryAfter(mapOf("Content-Type" to "text/html", "retry-after" to "120")))
        assertEquals("120", SiteGuard.retryAfter(mapOf("Retry-After" to "120")))
        assertNull(SiteGuard.retryAfter(mapOf("Content-Type" to "text/html")))
        assertNull(SiteGuard.retryAfter(null))
    }
}
