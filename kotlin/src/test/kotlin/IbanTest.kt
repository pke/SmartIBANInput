package app.smartiban

import kotlin.test.*

class IbanTest {
    @Test fun prefixes() {
        assertEquals("EJKO", analyze("d").allowed)
        assertEquals(Keyboard.Alpha, analyze("gb82").keyboard)
        assertEquals(Keyboard.Numeric, analyze("gb82west").keyboard)
        assertEquals(Keyboard.Alphanumeric, analyze("FR142004101005").keyboard)
        assertEquals("GB82 WEST", analyze("gb82 west").formatted)
    }
    @Test fun checksumAndRejection() {
        assertTrue(analyze("DE89370400440532013000").valid)
        assertEquals(Status.Checksum, analyze("DE89370400440532013001").status)
        for (bad in listOf("DE89A","DЕ","GB821","US","XK","DE８","DE\n"))
            assertEquals(Status.Format, analyze(bad).status)
    }
}

class ReplacementTest {
    @Test fun deleteAndRestoreBankLetterWithNumericSuffix() {
        val full = "GB82WEST12345698765432"
        val gap = full.removeRange(5, 6)
        assertEquals("", replacement(full, 5, 6, ""))
        assertEquals("GB82W", replacement(full, 0, 6, "GB82W"))
        assertFalse(analyze(gap).valid)
        assertEquals(Keyboard.Alpha, analyze(gap, 5).keyboard)
        assertEquals("", replacement(gap, 5, 5, "1"))
        assertEquals("E", replacement(gap, 5, 5, "e"))
        assertEquals("GB82WE", replacement(gap, 0, 5, "gb82we"))
        assertTrue(analyze(full).valid)
    }

    @Test fun replacementPreservesUnselectedTextAndRejectsAtomicFailures() {
        assertEquals("GB82WEST", replacement("",0,0,"gb82 west"))
        assertEquals("W", replacement("GB82TEST",4,5,"w"))
        assertEquals("T", replacement("GB82TEST",4,5,"1"))
        assertEquals("", replacement("GB82",4,4,"1"))
        assertEquals("", replacement("GB82",3,4,""))
    }
}

class GroupTest {
    @Test fun visualGapsFollowOnlyCompleteGroupsWithASuccessor() {
        assertEquals(emptyList(), groupBoundaries(4).toList())
        assertEquals(listOf(4), groupBoundaries(5).toList())
        assertEquals(listOf(4,8), groupBoundaries(12).toList())
        assertEquals(listOf(4,8,12), groupBoundaries(13).toList())
    }
}

class CaretTest {
    @Test fun caretChangesGuidanceOnly() {
        val full = "GB82 WEST 1234 5698 7654 32"
        assertEquals(Keyboard.Alpha, analyze(full,7).keyboard)
        assertEquals(Keyboard.Numeric, analyze(full,9).keyboard)
        assertEquals("0123456789", analyze(full,2).allowed)
        assertTrue(analyze(full,5).valid)
    }
}
