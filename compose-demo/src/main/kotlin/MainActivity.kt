package app.smartiban.composedemo

import android.content.ClipData
import android.content.ClipboardManager
import android.os.Build
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.background
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.Alignment
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.unit.sp
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import androidx.core.view.WindowCompat
import app.smartiban.*
import app.smartiban.compose.IbanField
import app.smartiban.compose.IbanSuggestionBar
import androidx.compose.ui.platform.LocalDensity
import app.smartiban.compose.NativeIbanField

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            var appearance by remember { mutableIntStateOf(0) }
            val dark = when (appearance) {
                1 -> false
                2 -> true
                else -> isSystemInDarkTheme()
            }
            val colors = when {
                Build.VERSION.SDK_INT >= 31 && dark -> dynamicDarkColorScheme(this)
                Build.VERSION.SDK_INT >= 31 -> dynamicLightColorScheme(this)
                dark -> darkColorScheme()
                else -> lightColorScheme()
            }
            SideEffect {
                WindowCompat.getInsetsController(window, window.decorView).apply {
                    isAppearanceLightStatusBars = !dark
                    isAppearanceLightNavigationBars = !dark
                }
            }
            MaterialTheme(colorScheme = colors) {
                Surface(Modifier.fillMaxSize()) {
                    Demo(appearance) { appearance = it }
                }
            }
        }
    }
}

@Composable
private fun Demo(appearance: Int, changeAppearance: (Int) -> Unit) {
    var native by remember { mutableStateOf(false) }
    var state by remember { mutableStateOf(analyze("")) }
    val context = LocalContext.current
    var copied by remember(state.value) { mutableStateOf(false) }
    Column(Modifier.safeDrawingPadding().imePadding()) {
        Column(
            Modifier.weight(1f).verticalScroll(rememberScrollState()).padding(20.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            var menuOpen by remember { mutableStateOf(false) }
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                Text("Compose", fontFamily = FontFamily.Monospace, style = MaterialTheme.typography.labelMedium)
                Text("SmartIBAN", Modifier.weight(1f).padding(start = 12.dp), style = MaterialTheme.typography.titleLarge)
                Box {
                    IconButton(onClick = { menuOpen = true },
                        modifier = Modifier.semantics { contentDescription = "Darstellung" }) {
                        Text(listOf("◐", "☀", "☾")[appearance], fontSize = 23.sp)
                    }
                    DropdownMenu(expanded = menuOpen, onDismissRequest = { menuOpen = false }) {
                        listOf("System", "Hell", "Dunkel").forEachIndexed { index, name ->
                            DropdownMenuItem(text = { Text(name) }, onClick = {
                                menuOpen = false
                                changeAppearance(index)
                            })
                        }
                    }
                }
            }
            Text("IBAN prüfen", style = MaterialTheme.typography.headlineMedium)
            val validationTint = when (state.status) {
                Status.Valid -> Color(0x3822C55E)
                Status.Checksum -> Color(0x38FF3B30)
                Status.Incomplete, Status.Format -> null
            }
            val fieldTint = validationTint ?: Color.Transparent
            Column(Modifier.fillMaxWidth().background(Color(0x14808080), MaterialTheme.shapes.extraLarge).padding(12.dp),
                verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Text(state.germanHeading, style = MaterialTheme.typography.bodyMedium)
                if (native) {
                    NativeIbanField(
                        state.value, { state = it },
                        Modifier.fillMaxWidth().background(fieldTint, MaterialTheme.shapes.extraSmall)
                            .padding(horizontal = 8.dp)
                    )
                } else {
                    IbanField(
                        state.value, { state = it }, Modifier.fillMaxWidth().heightIn(min = 76.dp),
                        showSupportingText = false,
                        textStyle = MaterialTheme.typography.titleMedium.copy(
                            fontFamily = FontFamily.Monospace, fontSize = 18.sp
                        ),
                        colors = OutlinedTextFieldDefaults.colors(
                            focusedContainerColor = fieldTint,
                            unfocusedContainerColor = fieldTint,
                            errorContainerColor = fieldTint
                        )
                    )
                }
                HorizontalDivider()
                Text(state.germanHint, style = MaterialTheme.typography.bodyMedium)
            }
            Surface(
                modifier = Modifier.fillMaxWidth(),
                shape = MaterialTheme.shapes.extraLarge,
                color = validationTint ?: Color(0x14808080),
                contentColor = MaterialTheme.colorScheme.onSurface,
            ) {
                Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text(
                        state.germanResult,
                        style = MaterialTheme.typography.titleMedium,
                    )
                    Text(state.value.ifEmpty { "—" }, fontFamily = FontFamily.Monospace)
                }
            }
            Button(
                enabled = state.valid, modifier = Modifier.fillMaxWidth(),
                onClick = {
                    context.getSystemService(ClipboardManager::class.java)
                        ?.setPrimaryClip(ClipData.newPlainText("IBAN", state.value))
                    copied = true
                }
            ) { Text(if (copied) "Kopiert" else "IBAN kopieren") }
            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                listOf("GB" to "GB82WEST12345698765432", "DE" to "DE89370400440532013000",
                    "Fehler" to "GB82WEST12345698765433", "Leeren" to "").forEach { (name, value) ->
                    OutlinedButton(
                        onClick = { state = analyze(value) }, modifier = Modifier.weight(1f),
                        contentPadding = PaddingValues(horizontal = 2.dp)
                    ) { Text(name) }
                }
            }
            Text("Eingabefeld", style = MaterialTheme.typography.titleMedium)
            SingleChoiceSegmentedButtonRow(Modifier.fillMaxWidth()) {
                listOf("Compose", "Android View").forEachIndexed { index, name ->
                    SegmentedButton(
                        selected = native == (index == 1),
                        enabled = state.status != Status.Format,
                        onClick = {
                            native = index == 1
                            state = editorState(state.value, state.value.length)
                        },
                        shape = SegmentedButtonDefaults.itemShape(index, 2)
                    ) { Text(name) }
                }
            }
        }
        if (WindowInsets.ime.getBottom(LocalDensity.current) > 0) {
            IbanSuggestionBar(state, { state = it }, Modifier.fillMaxWidth())
        }
    }
}
