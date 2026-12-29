package app.smartiban.view

import android.annotation.SuppressLint
import android.content.Context
import android.text.InputFilter
import android.text.InputType
import android.util.AttributeSet
import android.view.View
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputConnection
import android.view.inputmethod.InputMethodManager
import android.widget.EditText
import app.smartiban.*

/** Compact ASCII text with visual grouping. Selection indices exclude separators. */
@SuppressLint("AppCompatCustomView")
class IbanEditText @JvmOverloads constructor(
    context: Context, attrs: AttributeSet? = null, style: Int = android.R.attr.editTextStyle
) : EditText(context, attrs, style) {
    var onStateChange: ((IbanState) -> Unit)? = null
    val state: IbanState
        get() = editorState(text.toString(), minOf(selectionStart, selectionEnd).takeIf { it >= 0 } ?: length())

    private var ready = false
    private var advertisedType = 0

    init {
        inputType = ibanInputType("", 0, 0)
        isSingleLine = true
        textDirection = View.TEXT_DIRECTION_LTR
        isSaveEnabled = false
        filters = arrayOf(InputFilter { source, start, end, dest, from, to ->
            val inserted = source.subSequence(start, end).toString()
            replacement(dest.toString(), from, to, inserted).takeUnless { it == inserted }
        })
        showIbanGroups()
        ready = true
        if (length() > 0) setText(text.toString())
    }

    override fun onCreateInputConnection(info: EditorInfo): InputConnection? {
        val connection = super.onCreateInputConnection(info)
        // Keep the text key listener so pasting letters in numeric mode still works.
        advertisedType = ibanInputType(text.toString(), selectionStart, selectionEnd)
        info.inputType = advertisedType
        info.imeOptions = info.imeOptions or EditorInfo.IME_FLAG_FORCE_ASCII or
            EditorInfo.IME_FLAG_NO_PERSONALIZED_LEARNING
        return connection
    }

    override fun onSelectionChanged(selStart: Int, selEnd: Int) {
        super.onSelectionChanged(selStart, selEnd)
        if (ready) publish()
    }

    override fun onTextChanged(value: CharSequence?, start: Int, before: Int, count: Int) {
        super.onTextChanged(value, start, before, count)
        if (ready) publish()
    }

    private fun publish() {
        val next = ibanInputType(text.toString(), selectionStart, selectionEnd)
        if (isFocused && advertisedType != 0 && next != advertisedType) {
            advertisedType = next
            context.getSystemService(InputMethodManager::class.java)?.restartInput(this)
        }
        onStateChange?.invoke(state)
    }
}

/** Optional accessory. Place above the IME and call render from onStateChange. */
class IbanSuggestionBar(private val field: IbanEditText) : android.widget.LinearLayout(field.context) {
    private val row = android.widget.LinearLayout(context)
    private val scroll = android.widget.HorizontalScrollView(context)
    private var previous: Pair<List<String>, String>? = null

    init {
        gravity = android.view.Gravity.CENTER_VERTICAL
        val inset = (12 * resources.displayMetrics.density).toInt()
        setPadding(inset, 0, inset, 0)
        scroll.addView(row)
        addView(scroll, LayoutParams(0, LayoutParams.WRAP_CONTENT, 1f))
        addView(android.widget.Button(context, null, android.R.attr.borderlessButtonStyle).apply {
            isAllCaps = false
            text = "Fertig"
            isFocusable = false
            setOnClickListener {
                context.getSystemService(InputMethodManager::class.java)?.hideSoftInputFromWindow(field.windowToken, 0)
            }
        })
        render(field.state)
    }

    fun render(state: IbanState) {
        val content = state.countries to state.germanHint
        if (content == previous) return
        previous = content
        row.removeAllViews()
        scroll.scrollTo(0, 0)
        if (content.first.isEmpty()) row.addView(android.widget.TextView(context).apply { text = content.second })
        for (code in content.first) row.addView(android.widget.Button(context, null, android.R.attr.borderlessButtonStyle).apply {
            tag = "iban.country.$code"
            text = "${ibanFlag(code)} $code"
            isFocusable = false
            setOnClickListener {
                if (code in field.state.countries) {
                    field.setText(code)
                    field.setSelection(code.length)
                }
            }
        })
    }
}
