package app.smartiban.demo

import android.view.View
import androidx.test.core.app.ActivityScenario
import androidx.test.ext.junit.runners.AndroidJUnit4
import app.smartiban.Keyboard
import app.smartiban.Status
import app.smartiban.view.IbanEditText
import org.junit.Assert.*
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class ThemeTest {
    private fun MainActivity.find(label: String, flags: Int): View {
        val matches = ArrayList<View>()
        window.decorView.findViewsWithText(matches, label, flags)
        return matches.single()
    }

    private val MainActivity.field get() =
        find("IBAN", View.FIND_VIEWS_WITH_CONTENT_DESCRIPTION) as IbanEditText

    @Test fun recreationPreservesDraftAndSelection() {
        ActivityScenario.launch(MainActivity::class.java).use { scenario ->
            fun verify(value: String, start: Int, end: Int, status: Status) {
                // AppCompat recreates the Activity when the requested night mode changes.
                scenario.recreate()
                scenario.onActivity { activity ->
                    val field = activity.field
                    assertEquals(value, field.text.toString())
                    assertEquals(start, field.selectionStart)
                    assertEquals(end, field.selectionEnd)
                    assertEquals(status, field.state.status)
                    assertEquals(Keyboard.Alpha, field.state.keyboard)
                    assertEquals(status == Status.Valid,
                        activity.find("IBAN kopieren", View.FIND_VIEWS_WITH_TEXT).isEnabled)
                }
            }
            scenario.onActivity {
                it.field.setText("GB82WEST12345698765432")
                it.field.requestFocus()
                it.field.setSelection(5, 7)
            }
            verify("GB82WEST12345698765432", 5, 7, Status.Valid)
            scenario.onActivity {
                it.field.setSelection(6)
                it.field.text.delete(5, 6)
            }
            verify("GB82WST12345698765432", 5, 5, Status.Format)
            scenario.onActivity {
                it.field.text.insert(5, "e")
                it.field.text.replace(21, 22, "3")
                it.field.setSelection(6)
            }
            verify("GB82WEST12345698765433", 6, 6, Status.Checksum)
            scenario.onActivity { it.field.setText("GB82"); it.field.setSelection(4) }
            verify("GB82", 4, 4, Status.Incomplete)
            scenario.onActivity { it.field.setText(""); it.field.setSelection(0) }
            verify("", 0, 0, Status.Incomplete)
        }
    }
}
