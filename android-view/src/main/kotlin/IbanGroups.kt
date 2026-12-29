package app.smartiban.view

import android.graphics.Canvas
import android.graphics.Paint
import android.text.Editable
import android.text.InputType
import android.text.Spanned
import android.text.TextWatcher
import android.text.style.ReplacementSpan
import android.widget.EditText
import app.smartiban.Keyboard
import app.smartiban.analyze
import app.smartiban.groupBoundaries
import kotlin.math.ceil

internal fun ibanInputType(text: String, start: Int, end: Int): Int {
    val caret = minOf(start, end).takeIf { it >= 0 } ?: text.length
    return when (analyze(text, caret).keyboard) {
        Keyboard.Numeric -> InputType.TYPE_CLASS_NUMBER
        else -> InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_CAP_CHARACTERS or
            InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS
    }
}

// Give the last glyph in each group extra advance. The IME, clipboard and
// selection keep operating on compact text, with no synthetic cursor stops.
private class GroupEnd : ReplacementSpan() {
    override fun getSize(paint: Paint, text: CharSequence, start: Int, end: Int,
                         fm: Paint.FontMetricsInt?): Int =
        ceil(paint.measureText(text, start, end) + paint.measureText(" ")).toInt()

    override fun draw(canvas: Canvas, text: CharSequence, start: Int, end: Int,
                      x: Float, top: Int, y: Int, bottom: Int, paint: Paint) {
        canvas.drawText(text, start, end, x, y.toFloat(), paint)
    }
}

internal fun EditText.showIbanGroups() {
    textDirection = android.view.View.TEXT_DIRECTION_LTR
    addTextChangedListener(object : TextWatcher {
        override fun beforeTextChanged(s: CharSequence, start: Int, count: Int, after: Int) = Unit
        override fun onTextChanged(s: CharSequence, start: Int, before: Int, count: Int) = Unit
        override fun afterTextChanged(s: Editable) {
            s.getSpans(0, s.length, GroupEnd::class.java).forEach(s::removeSpan)
            for (end in groupBoundaries(s.length)) {
                s.setSpan(GroupEnd(), end - 1, end, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            }
        }
    })
}
