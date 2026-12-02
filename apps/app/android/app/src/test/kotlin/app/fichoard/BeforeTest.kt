package app.fichoard

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class BeforeTest {
    @Test
    fun theServerTheSignInAndTheReaderSettingsAreHandedOver() {
        val all = mapOf(
            "server" to "https://hoard.example",
            "session" to "fh_abc",
            "reader.theme" to "sepia",
            "reader.size" to 20,
            "reader.justify" to true,
            "reader.view" to false,
        )

        assertEquals(all, Before.kept(all))
    }

    @Test
    fun nothingElseIs() {
        val kept = Before.kept(
            mapOf(
                "server" to "https://hoard.example",
                "something.else" to "x",
                "readerish" to "x",
                "reader.odd" to 1.5f,
                "reader.set" to setOf("a"),
                "session" to null,
            ),
        )

        assertEquals(mapOf("server" to "https://hoard.example"), kept)
    }

    @Test
    fun aPhoneThatNeverHadItHandsOverNothing() {
        assertTrue(Before.kept(emptyMap<String, Any>()).isEmpty())
    }
}
