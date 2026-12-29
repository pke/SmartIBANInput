package app.smartiban

import java.util.Locale

/** German presentation helpers. Hosts may supply their own wording from section and keyboard. */
val IbanState.germanHint: String get() {
    val prompt = when (section) {
        Section.CountryCode -> "Ländercode eingeben"
        Section.CheckDigits -> "Prüfziffern eingeben"
        Section.BankIdentifier -> "Bankkennung eingeben"
        Section.NationalAccount -> "Kontodaten eingeben"
        Section.Complete -> if (valid) "Prüfsumme stimmt" else "Prüfsumme falsch"
    }
    return when (keyboard) {
        Keyboard.Alpha -> "$prompt · Buchstaben"
        Keyboard.Numeric -> "$prompt · Ziffern"
        Keyboard.Alphanumeric -> "$prompt · Buchstaben und Ziffern"
        null -> prompt
    }
}

fun ibanFlag(code: String) = code.map { String(Character.toChars(127397 + it.code)) }.joinToString("")

val IbanState.germanHeading: String get() {
    if (expectedLength == 0) return "Land auswählen  ·  ${value.length} Zeichen"
    val code = value.take(2)
    val country = Locale.forLanguageTag("de-$code").getDisplayCountry(Locale.GERMAN)
    return "${ibanFlag(code)}  $code  $country  ·  ${value.length}/$expectedLength"
}

val IbanState.germanResult: String get() = when (status) {
    Status.Valid -> "✓ IBAN gültig"
    Status.Checksum -> "Prüfsumme falsch"
    Status.Incomplete -> "Unvollständig"
    Status.Format -> "Ungültiges Format"
} + " · Ohne Leerzeichen"
