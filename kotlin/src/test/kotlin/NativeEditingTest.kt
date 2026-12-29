package app.smartiban
import kotlin.test.*

class NativeEditingTest {
    @Test fun viewState() {
        val full = "GB82WEST12345698765432"
        assertEquals(Section.CountryCode, analyze("").section)
        assertEquals(Section.CheckDigits, analyze("GB").section)
        assertEquals(Section.BankIdentifier, analyze("GB82 WEST 1234", 7).section)
        assertEquals(Section.NationalAccount, analyze("DE8937040044").section)
        assertEquals(Section.Complete, analyze(full).section)
        assertTrue(editorState("G", 0).countries.isEmpty())
        assertEquals(listOf("GB", "GE", "GI", "GL", "GR", "GT"), editorState("G", 1).countries)
        assertTrue(editorState(full, 6).valid)
        assertEquals(Keyboard.Numeric, editorState(full, 14).keyboard)
        assertEquals(Keyboard.Alpha, editorState(full, 6).keyboard)
        val gap = editorState(full.removeRange(5, 6), 5)
        assertFalse(gap.valid)
        assertEquals("GB82 WST1 2345 6987 6543 2", gap.formatted)
        assertEquals(Keyboard.Alpha, gap.keyboard)
        assertEquals(Status.Checksum, editorState(full.dropLast(1) + "3", 22).status)
    }
}
