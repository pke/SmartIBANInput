package app.smartiban.composedemo

import android.content.Intent
import android.view.KeyEvent
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import androidx.test.uiautomator.By
import androidx.test.uiautomator.UiDevice
import androidx.test.uiautomator.Until
import org.junit.Test
import org.junit.runner.RunWith

@RunWith(AndroidJUnit4::class)
class SuggestionTest {
    @Test fun countryCompletionAndTheme() {
        val instrumentation = InstrumentationRegistry.getInstrumentation()
        val context = instrumentation.targetContext
        val device = UiDevice.getInstance(instrumentation)
        val activity = instrumentation.startActivitySync(
            Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        )
        fun text(value: String) = checkNotNull(device.wait(Until.findObject(
            By.pkg(context.packageName).text(value)), 5000)) { "Missing $value" }
        try {
            checkNotNull(device.wait(Until.findObject(
                By.pkg(context.packageName).clazz("android.widget.EditText")), 5000)).click()
            device.pressKeyCode(KeyEvent.KEYCODE_G)
            text("🇬🇧 GB").click()
            text("Prüfziffern eingeben · Ziffern")
            device.pressKeyCode(KeyEvent.KEYCODE_8)
            device.pressKeyCode(KeyEvent.KEYCODE_2)
            text("Bankkennung eingeben · Buchstaben")
            text("Fertig").click()
            for (mode in listOf("Hell", "System")) {
                checkNotNull(device.wait(Until.findObject(By.desc("Darstellung")), 5000)).click()
                text(mode).click()
                device.waitForIdle()
                text("GB82")
                text("Bankkennung eingeben · Buchstaben")
            }
        } finally {
            instrumentation.runOnMainSync { activity.finish() }
        }
    }
}
