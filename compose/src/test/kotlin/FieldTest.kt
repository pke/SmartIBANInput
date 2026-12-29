package app.smartiban.compose

import androidx.compose.ui.text.input.KeyboardType
import kotlin.test.*

class FieldTest {
    @Test fun keyboardFollowsAcceptedEdits() {
        assertNull(edit("de89X"))
        assertEquals(KeyboardType.Number, edit("de")?.inputType())
        assertEquals(KeyboardType.Ascii, edit("gb82")?.inputType())
        assertEquals(KeyboardType.Number, edit("gb82WEST")?.inputType())
        assertEquals(false, edit("DE89370400440532013001")?.valid)
    }
}

class GroupingTest {
    @Test fun groupingMapsBothSidesOfEachSpaceToOneLogicalPosition() {
        val result = grouping.filter(androidx.compose.ui.text.AnnotatedString("DE8937040"))
        assertEquals("DE89 3704 0", result.text.text)
        val offsets = result.offsetMapping
        assertEquals(4, offsets.transformedToOriginal(4))
        assertEquals(4, offsets.transformedToOriginal(5))
        assertEquals(8, offsets.transformedToOriginal(10))
        assertEquals(11, offsets.originalToTransformed(9))
        for (i in 0..9) assertEquals(i, offsets.transformedToOriginal(offsets.originalToTransformed(i)))
    }
}

class PasteTest {
    @Test fun pastedSpacesDoNotMoveTheCaretIntoTheSuffix() {
        val draft = androidx.compose.ui.text.input.TextFieldValue("de89 37 040044", androidx.compose.ui.text.TextRange(10))
        val next = normalizeDraft(draft)
        assertEquals("DE8937040044", next?.text)
        assertEquals(8, next?.selection?.start)
    }
}

class CaretTest {
    @Test fun keyboardFollowsSelectionInCompleteField() {
        val state = app.smartiban.analyze("GB82WEST12345698765432")
        assertEquals(KeyboardType.Ascii, state.inputType(5))
        assertEquals(KeyboardType.Number, state.inputType(9))
        assertTrue(state.valid)
    }
}

class CorrectionTest {
    @Test fun repairingBankCodeRetainsNumericSuffix() {
        val full = "GB82WEST12345698765432"
        fun draft(text: String, caret: Int) = androidx.compose.ui.text.input.TextFieldValue(
            text, androidx.compose.ui.text.TextRange(caret))
        val gap = full.removeRange(5, 6)
        assertEquals(draft(gap, 5), normalizeDraft(draft(gap, 5), full))
        assertEquals(KeyboardType.Ascii, app.smartiban.editorState(gap, 5).inputType(5))
        assertNull(normalizeDraft(draft(gap.replaceRange(5, 5, "1"), 6), gap))
        assertEquals(draft(full, 6), normalizeDraft(draft(full.replaceRange(5, 6, "e"), 6), gap))
        assertEquals(draft(gap, 7), normalizeDraft(draft(gap, 7), gap))
    }
}
