package app.smartiban.demo

import android.content.ClipData
import android.content.ClipboardManager
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.view.ViewGroup.LayoutParams.*
import android.widget.*
import androidx.appcompat.app.AppCompatActivity
import androidx.appcompat.app.AppCompatDelegate
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat
import app.smartiban.*
import app.smartiban.view.IbanEditText
import app.smartiban.view.IbanSuggestionBar
import com.google.android.material.button.MaterialButton
import com.google.android.material.color.DynamicColors

// Keep the draft in memory across configuration changes only. Never put
// account data into the activity's persisted saved-state bundle.
class DemoDraft : ViewModel() {
    var value = ""
    var start = 0
    var end = 0
    var focused = false
}

class MainActivity : AppCompatActivity() {
    private lateinit var field: IbanEditText
    private val draft by lazy { ViewModelProvider(this)[DemoDraft::class.java] }

    override fun onDestroy() {
        if (isChangingConfigurations) {
            draft.value = field.text.toString()
            draft.start = field.selectionStart
            draft.end = field.selectionEnd
            draft.focused = field.hasFocus()
        }
        super.onDestroy()
    }

    private fun dp(value: Int) = (value * resources.displayMetrics.density).toInt()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        DynamicColors.applyToActivityIfAvailable(this)
        val scroll = ScrollView(this)
        val stack = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(20), dp(12), dp(20), dp(20))
        }
        scroll.addView(stack)
        field = IbanEditText(this)
        val bar = IbanSuggestionBar(field)
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            addView(scroll, LinearLayout.LayoutParams(MATCH_PARENT, 0, 1f))
            addView(bar, MATCH_PARENT, WRAP_CONTENT)
        }
        ViewCompat.setOnApplyWindowInsetsListener(root) { view, insets ->
            bar.visibility = if (insets.isVisible(WindowInsetsCompat.Type.ime()) && field.hasFocus())
                android.view.View.VISIBLE else android.view.View.GONE
            val bars = insets.getInsets(WindowInsetsCompat.Type.systemBars() or
                WindowInsetsCompat.Type.displayCutout() or WindowInsetsCompat.Type.ime())
            view.setPadding(bars.left, bars.top, bars.right, bars.bottom)
            insets
        }
        fun label(title: String, size: Float, parentLayout: LinearLayout = stack) = TextView(this).apply {
            text = title
            textSize = size
            setPadding(0, dp(14), 0, dp(8))
            parentLayout.addView(this)
        }

        val nav = LinearLayout(this).apply { gravity = android.view.Gravity.CENTER_VERTICAL }
        val badge = label("View", 13f, nav)
        badge.typeface = android.graphics.Typeface.MONOSPACE
        badge.setPadding(0, 0, dp(12), 0)
        label("SmartIBAN", 21f, nav).apply {
            setPadding(0, 0, 0, 0)
            layoutParams = LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f)
        }
        val modes = listOf("System" to AppCompatDelegate.MODE_NIGHT_FOLLOW_SYSTEM,
            "Hell" to AppCompatDelegate.MODE_NIGHT_NO, "Dunkel" to AppCompatDelegate.MODE_NIGHT_YES)
        nav.addView(Button(this, null, android.R.attr.borderlessButtonStyle).apply {
            text = when (delegate.localNightMode) {
                AppCompatDelegate.MODE_NIGHT_NO -> "☀"
                AppCompatDelegate.MODE_NIGHT_YES -> "☾"
                else -> "◐"
            }
            textSize = 23f
            contentDescription = "Darstellung"
            setOnClickListener { anchor ->
                val menu = PopupMenu(this@MainActivity, anchor)
                for ((name, mode) in modes) menu.menu.add(name).setOnMenuItemClickListener {
                    delegate.localNightMode = mode
                    true
                }
                menu.show()
            }
        }, dp(48), dp(48))
        stack.addView(nav)
        label("IBAN prüfen", 28f)
        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = GradientDrawable().apply { cornerRadius = dp(22).toFloat(); setColor(0x14808080) }
            setPadding(dp(12), 0, dp(12), dp(6))
        }
        stack.addView(card)
        val heading = label("", 14f, card)
        field.apply {
            hint = "GB82 WEST …"
            contentDescription = "IBAN"
            typeface = android.graphics.Typeface.create("monospace", android.graphics.Typeface.BOLD)
            textSize = 19f
            minHeight = dp(76)
        }
        val fieldTint = GradientDrawable().apply { cornerRadius = dp(6).toFloat() }
        card.addView(FrameLayout(this).apply {
            background = fieldTint
            setPadding(dp(4), 0, dp(4), 0)
            addView(field, MATCH_PARENT, WRAP_CONTENT)
        }, MATCH_PARENT, WRAP_CONTENT)
        val status = label("", 14f, card).apply { setPadding(0, dp(4), 0, dp(6)) }
        val samples = LinearLayout(this)
        for ((title, example) in listOf("GB" to "GB82WEST12345698765432", "DE" to "DE89370400440532013000",
                "Fehler" to "GB82WEST12345698765433", "Leeren" to "")) {
            samples.addView(MaterialButton(this, null, com.google.android.material.R.attr.materialButtonOutlinedStyle).apply {
                text = title
                setPadding(dp(2), 0, dp(2), 0)
                minHeight = dp(48)
                setOnClickListener {
                    field.setText(example)
                    field.setSelection(field.length())
                    field.requestFocus()
                }
            }, LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f))
        }

        val tint = GradientDrawable().apply { cornerRadius = dp(22).toFloat() }
        val panel = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = tint
            setPadding(dp(14), 0, dp(14), dp(6))
        }
        stack.addView(panel, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT).apply {
            topMargin = dp(12)
            bottomMargin = dp(6)
        })
        val title = label("Ohne Leerzeichen", 18f, panel)
        val output = label("", 16f, panel).apply { setPadding(0, 0, 0, dp(8)) }
        val copy = MaterialButton(this).apply {
            text = "IBAN kopieren"
            setOnClickListener {
                if (field.state.valid) {
                    getSystemService(ClipboardManager::class.java)?.setPrimaryClip(ClipData.newPlainText("IBAN", field.state.value))
                    status.text = "IBAN kopiert"
                }
            }
        }
        output.typeface = android.graphics.Typeface.MONOSPACE
        stack.addView(copy)
        stack.addView(samples)
        field.onStateChange = { state ->
            heading.text = state.germanHeading
            status.text = state.germanHint
            bar.render(state)
            val validationTint = when (state.status) {
                Status.Valid -> 0x3822C55E
                Status.Checksum -> 0x38FF3B30
                Status.Incomplete, Status.Format -> null
            }
            fieldTint.setColor(validationTint ?: android.graphics.Color.TRANSPARENT)
            tint.setColor(validationTint ?: 0x14808080)
            title.text = state.germanResult
            output.text = state.value.ifEmpty { "—" }
            copy.isEnabled = state.valid
        }
        setContentView(root)
        // The editor already accepted this exact draft, including a possible
        // temporary gap in WEST. Re-applying the paste filter would discard it.
        val filters = field.filters
        field.filters = emptyArray()
        try {
            field.setText(draft.value)
        } finally {
            field.filters = filters
        }
        draft.value = ""
        if (draft.focused) field.requestFocus()
        field.setSelection(draft.start.coerceIn(0, field.length()), draft.end.coerceIn(0, field.length()))
        field.onStateChange?.invoke(field.state)
    }
}
