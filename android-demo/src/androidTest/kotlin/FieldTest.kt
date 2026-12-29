package app.smartiban.demo

import android.content.Intent
import android.text.InputType
import android.view.View
import android.view.inputmethod.EditorInfo
import android.widget.Button
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import app.smartiban.countries
import app.smartiban.view.IbanEditText
import org.junit.Assert.*
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class FieldTest {
    @Test fun correctionAndKeyboardHints() {
        val instrumentation = InstrumentationRegistry.getInstrumentation()
        val activity = instrumentation.startActivitySync(
            Intent(instrumentation.targetContext, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        ) as MainActivity
        try {
            instrumentation.runOnMainSync {
                fun find(label: String, flags: Int): View {
                    val results = ArrayList<View>()
                    activity.window.decorView.findViewsWithText(results, label, flags)
                    return results.single()
                }
                val field = find("IBAN", View.FIND_VIEWS_WITH_CONTENT_DESCRIPTION) as IbanEditText
                val copy = find("IBAN kopieren", View.FIND_VIEWS_WITH_TEXT) as Button
                fun keyboard(): Int {
                    val info = EditorInfo()
                    assertNotNull(field.onCreateInputConnection(info))
                    return info.inputType and InputType.TYPE_MASK_CLASS
                }
                field.requestFocus()
                field.setText("g")
                field.setSelection(1)
                assertTrue("GB" in field.state.countries)
                activity.window.decorView.findViewWithTag<Button>("iban.country.GB").performClick()
                assertEquals("GB", field.text.toString())
                assertEquals(2, field.selectionStart)
                assertEquals(InputType.TYPE_CLASS_NUMBER, keyboard())
                field.text.append("82 west 1234 5698 7654 32")
                assertTrue(copy.isEnabled)
                field.setSelection(14)
                assertEquals(InputType.TYPE_CLASS_NUMBER, keyboard())
                field.setSelection(6)
                assertEquals(InputType.TYPE_CLASS_TEXT, keyboard())
                field.text.delete(5, 6)
                assertEquals(5, field.selectionStart)
                assertFalse(copy.isEnabled)
                field.text.insert(5, "1")
                assertEquals(5, field.selectionStart)
                field.text.insert(5, "e")
                assertEquals(6, field.selectionStart)
                assertEquals("GB82 WEST 1234 5698 7654 32", field.state.formatted)
                assertTrue(copy.isEnabled)
                field.text.replace(21, 22, "3")
                assertFalse(copy.isEnabled)
            }
        } finally {
            instrumentation.runOnMainSync { activity.finish() }
        }
    }
}
