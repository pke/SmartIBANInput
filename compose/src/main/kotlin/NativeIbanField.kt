package app.smartiban.compose

import androidx.compose.foundation.layout.heightIn
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import app.smartiban.IbanState
import app.smartiban.view.IbanEditText

/** Alternative Compose host for keyboards that need immediate InputConnection restarts. */
@Composable
fun NativeIbanField(value: String, onChange: (IbanState) -> Unit, modifier: Modifier = Modifier) {
    val colors = MaterialTheme.colorScheme
    AndroidView(
        modifier = modifier.heightIn(min = 56.dp),
        factory = { context -> IbanEditText(context).apply {
            hint = "IBAN"
            contentDescription = "IBAN"
        } },
        update = { field ->
            field.setTextColor(colors.onSurface.toArgb())
            field.setHintTextColor(colors.onSurfaceVariant.toArgb())
            field.backgroundTintList = android.content.res.ColorStateList.valueOf(colors.primary.toArgb())
            if (value != field.text.toString()) {
                field.onStateChange = null
                field.setText(value)
                field.setSelection(field.length())
            }
            field.onStateChange = onChange
        }
    )
}
