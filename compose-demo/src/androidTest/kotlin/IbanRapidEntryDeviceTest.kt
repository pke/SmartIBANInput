package app.smartiban.composedemo

import android.content.Intent
import android.os.SystemClock
import android.provider.Settings
import android.view.MotionEvent
import android.view.InputDevice
import android.view.accessibility.AccessibilityNodeInfo
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import androidx.test.uiautomator.By
import androidx.test.uiautomator.UiDevice
import androidx.test.uiautomator.Until
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Opt in on Pixel 8 with German QWERTZ and its numeric pad. */
@RunWith(AndroidJUnit4::class)
class IbanRapidEntryDeviceTest {
    private data class Grid(val x: Int, val y: Int, val dx: Int, val dy: Int) {
        fun center(c: Char): Pair<Int, Int> {
            val digit = c - '1'
            require(digit in 0..8)
            return x + digit % 3 * dx to y + digit / 3 * dy
        }
    }

    @Test fun rapidTransitions() {
        val args = InstrumentationRegistry.getArguments()
        val interval = args.getString("ibanInterval")?.toLongOrNull()
        assumeTrue(interval != null)
        val period = requireNotNull(interval)
        require(period > 45)
        val trials = args.getString("ibanTrials")?.toInt() ?: 3
        require(trials > 0)
        val instrumentation = InstrumentationRegistry.getInstrumentation()
        val context = instrumentation.targetContext
        val device = UiDevice.getInstance(instrumentation)
        check(device.displayWidth == 1080 && device.displayHeight == 2400)
        val ime = Settings.Secure.getString(context.contentResolver, Settings.Secure.DEFAULT_INPUT_METHOD)
            .substringBefore('/')
        val activity = instrumentation.startActivitySync(
            Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        ) as MainActivity
        try {
            if (args.getString("native") == "true") {
                checkNotNull(device.wait(Until.findObject(By.text("Android View")), 5000)).click()
                device.waitForIdle()
            }
            val selector = By.clazz("android.widget.EditText").pkg(context.packageName)
            checkNotNull(device.wait(Until.findObject(selector), 5000)).click()
            fun field(node: AccessibilityNodeInfo?): AccessibilityNodeInfo? {
                if (node == null || node.className == "android.widget.EditText") return node
                for (i in 0 until node.childCount) field(node.getChild(i))?.let { return it }
                return null
            }
            val expected = "GB82WEST12345698765432"
            // Key centers measured in the 690 px high reference screenshot.
            val (letters, digits) = when (ime) {
                "com.touchtype.swiftkey" -> listOf(155 to 546, 186 to 589, 46 to 505,
                    78 to 505, 63 to 547, 139 to 505) to Grid(31, 505, 62, 42)
                "com.google.android.inputmethod.latin" -> listOf(155 to 531, 185 to 577, 47 to 486,
                    78 to 486, 64 to 532, 140 to 486) to Grid(40, 489, 77, 45)
                else -> error("Unsupported IME $ime")
            }
            val positions = "GBWEST".toList().zip(letters).toMap()
            Thread.sleep(1200)
            val failures = mutableListOf<String>()
            repeat(trials) { trial ->
                if (trial > 0) {
                    checkNotNull(device.findObject(By.text("Leeren"))).click()
                    Thread.sleep(700)
                }
                if (device.findObject(selector)?.isFocused != true) {
                    checkNotNull(device.findObject(selector)).click()
                    Thread.sleep(500)
                }
                val start = SystemClock.uptimeMillis()
                val times = mutableListOf<Long>()
                expected.forEachIndexed { index, c ->
                    val (x, y) = positions[c] ?: digits.center(c)
                    Thread.sleep(maxOf(0L, start + index * period - SystemClock.uptimeMillis()))
                    instrumentation.runOnMainSync { check(activity.hasWindowFocus()) }
                    times += SystemClock.uptimeMillis() - start
                    val down = SystemClock.uptimeMillis()
                    fun send(action: Int) {
                        val event = MotionEvent.obtain(down, SystemClock.uptimeMillis(), action,
                            x * 2400f / 690, y * 2400f / 690, 0)
                        event.source = InputDevice.SOURCE_TOUCHSCREEN
                        try {
                            check(instrumentation.uiAutomation.injectInputEvent(event, false))
                        } finally {
                            event.recycle()
                        }
                    }
                    send(MotionEvent.ACTION_DOWN)
                    Thread.sleep(45)
                    send(MotionEvent.ACTION_UP)
                }
                Thread.sleep(500)
                val editor = checkNotNull(field(instrumentation.uiAutomation.rootInActiveWindow))
                val visible = editor.text.toString()
                val compact = visible.replace(" ", "")
                val caret = editor.textSelectionStart
                if (compact != expected || caret != editor.textSelectionEnd ||
                    caret !in listOf(expected.length, visible.length)) {
                    failures += "trial $trial: $visible at $caret"
                }
                println("IBAN $ime trial $trial: ${compact.length} characters, cursor $caret, taps (ms) $times")
            }
            assertTrue(failures.joinToString(), failures.isEmpty())
        } finally {
            instrumentation.runOnMainSync { activity.finish() }
        }
    }
}
