package app.smartiban.compose

import androidx.compose.runtime.*
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.layout.*
import androidx.compose.material3.TextButton
import androidx.compose.ui.Alignment
import androidx.compose.ui.platform.LocalSoftwareKeyboardController
import androidx.compose.ui.unit.dp
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextRange
import androidx.compose.ui.text.input.*
import app.smartiban.*

import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextFieldColors
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.ui.Modifier

internal fun IbanState.inputType(caret: Int = value.length) = when (analyze(value, caret).keyboard) {
    Keyboard.Numeric -> KeyboardType.Number
    Keyboard.Alpha -> KeyboardType.Ascii
    Keyboard.Alphanumeric, null -> KeyboardType.Text
}

internal fun edit(text: String) = analyze(text).takeUnless { it.status == Status.Format }

@Composable
fun IbanField(
    value: String,
    onChange: (IbanState) -> Unit,
    modifier: Modifier = Modifier,
    colors: TextFieldColors = OutlinedTextFieldDefaults.colors(),
    showSupportingText: Boolean = true,
    textStyle: androidx.compose.ui.text.TextStyle = androidx.compose.material3.LocalTextStyle.current
) {
    val state = editorState(value, value.length)
    var editor by remember { mutableStateOf(TextFieldValue(state.value, TextRange(state.value.length))) }
    val displayed = if (editor.text == state.value) editor else TextFieldValue(state.value, TextRange(state.value.length))
    SideEffect { editor = displayed }
    val supporting: (@Composable () -> Unit)? = if (!showSupportingText) null else ({
            Text(when {
                state.status == Status.Checksum -> "Prüfsumme falsch"
                state.status == Status.Format -> "Ungültiges Format"
                state.value.length == 1 -> state.countries.joinToString(" · ")
                else -> ""
            })
    })
    OutlinedTextField(
        value = displayed,
        textStyle = textStyle,
        visualTransformation = grouping,
        modifier = modifier,
        colors = colors,
        onValueChange = { draft ->
            normalizeDraft(draft, displayed.text)?.let { next ->
                editor = next
                if (next.text != state.value || next.selection.min != displayed.selection.min)
                    onChange(editorState(next.text, next.selection.min))
            }
        },
        label = { Text("IBAN") },
        singleLine = true,
        keyboardOptions = KeyboardOptions(
            capitalization = KeyboardCapitalization.Characters,
            autoCorrectEnabled = false,
            keyboardType = state.inputType(displayed.selection.min)
        ),
        isError = state.status == Status.Checksum || state.status == Status.Format,
        supportingText = supporting
    )
}

internal fun normalizeDraft(draft: TextFieldValue, previous: String = ""): TextFieldValue? {
    // Deleting a letter can leave a digit in its slot until the next edit.
    // Ask the same Kotlin filter as EditText about the changed range.
    if (draft.text == previous) return draft
    val state = edit(draft.text) ?: run {
        val start = previous.commonPrefixWith(draft.text).length
        val suffix = previous.drop(start).commonSuffixWith(draft.text.drop(start)).length
        val end = previous.length - suffix
        val inserted = draft.text.substring(start, draft.text.length - suffix)
        if (replacement(previous, start, end, inserted) == inserted) return draft
        return null
    }
    if (draft.text == state.value) return draft
    fun offset(index: Int) = draft.text.take(index).count { it != ' ' && it != '\u00a0' }
    return TextFieldValue(state.value, TextRange(offset(draft.selection.start), offset(draft.selection.end)))
}

// Spaces are presentation only. The IME edits compact text, including at a boundary.
internal val grouping = VisualTransformation { original ->
    val display = original.text.chunked(4).joinToString(" ")
    TransformedText(AnnotatedString(display), object : OffsetMapping {
        override fun originalToTransformed(offset: Int) = offset + (offset - 1).coerceAtLeast(0) / 4
        override fun transformedToOriginal(offset: Int) = offset - offset / 5
    })
}

/** Optional companion to either controlled field, inside an imePadding container. */
@Composable
fun IbanSuggestionBar(state: IbanState, onChange: (IbanState) -> Unit, modifier: Modifier = Modifier) {
    val controller = LocalSoftwareKeyboardController.current
    Row(modifier.padding(horizontal = 12.dp), verticalAlignment = Alignment.CenterVertically) {
        key(state.countries, state.germanHint) {
            Row(Modifier.weight(1f).horizontalScroll(rememberScrollState())) {
                if (state.countries.isEmpty()) Text(state.germanHint)
                for (code in state.countries) {
                    TextButton(onClick = { onChange(analyze(code)) }) { Text("${ibanFlag(code)} $code") }
                }
            }
        }
        TextButton(onClick = { controller?.hide() }) { Text("Fertig") }
    }
}
