package app.smartiban

enum class Section { CountryCode, CheckDigits, BankIdentifier, NationalAccount, Complete }
enum class Keyboard { Alpha, Numeric, Alphanumeric }
enum class Status { Format, Incomplete, Checksum, Valid }
data class IbanState(
    val status: Status = Status.Format,
    val value: String = "",
    val allowed: String = "",
    val keyboard: Keyboard? = null,
    val expectedLength: Int = 0,
    val caret: Int = value.length
) {
    val section get() = when {
        caret < 2 -> Section.CountryCode
        caret < 4 -> Section.CheckDigits
        expectedLength > 0 && caret >= expectedLength -> Section.Complete
        value.take(2) == "DE" && caret < 12 -> Section.BankIdentifier
        value.take(2) in listOf("GB", "IE", "NL") && caret < 8 -> Section.BankIdentifier
        else -> Section.NationalAccount
    }
    val valid get() = status == Status.Valid
    val formatted get() = value.chunked(4).joinToString(" ")
}

private const val letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
private const val digits = "0123456789"

fun analyze(text: String): IbanState {
    val value = buildString {
        for (c in text) when (c) {
            ' ', '\u00A0' -> continue
            in 'a'..'z' -> append(c.uppercaseChar())
            in 'A'..'Z', in '0'..'9' -> append(c)
            else -> return IbanState()
        }
    }
    val n = value.length
    if (n < 2) {
        val next = masks.keys.filter { it.startsWith(value) }.map { it[n] }.distinct()
        if (next.isEmpty()) return IbanState()
        return IbanState(Status.Incomplete, value, next.joinToString(""), Keyboard.Alpha)
    }
    val mask = masks[value.take(2)] ?: return IbanState()
    if (n > mask.length) return IbanState()
    for (i in 2 until n) {
        if (mask[i] == 'n' && value[i] !in digits || mask[i] == 'a' && value[i] !in letters)
            return IbanState()
    }
    if (n < mask.length) {
        val (allowed, keyboard) = when (mask[n]) {
            'n' -> digits to Keyboard.Numeric
            'a' -> letters to Keyboard.Alpha
            else -> digits + letters to Keyboard.Alphanumeric
        }
        return IbanState(Status.Incomplete, value, allowed, keyboard, mask.length)
    }
    val remainder = (value.drop(4) + value.take(4)).fold(0) { acc, c ->
        (acc * (if (c in digits) 10 else 100) + c.digitToInt(36)) % 97
    }
    val valid = value.substring(2, 4).toInt() in 2..98 && remainder == 1
    return IbanState(if (valid) Status.Valid else Status.Checksum, value, expectedLength = n)
}

/** Android InputFilter replacement for a compact, normalized field. */
fun replacement(current: String, start: Int, end: Int, inserted: String): String {
    // Backspace can temporarily move a digit into a letter slot. An IME may
    // delete just that letter or resubmit the shortened composing prefix.
    if (inserted.length < end - start && current.startsWith(inserted, start)) return inserted
    val result = analyze(current.replaceRange(start, end, inserted))
    if (result.status == Status.Format) return current.substring(start, end)
    return result.value.substring(start, result.value.length - (current.length - end))
}
fun groupBoundaries(length: Int) = 4 until length step 4

/** Zero-based UTF-16 selection start in the supplied text, including any grouping spaces. */
fun analyze(text: String, caret: Int): IbanState {
    val full = analyze(text)
    if (caret >= text.length) return full
    val hint = analyze(text.take(caret.coerceAtLeast(0)))
    return full.copy(caret = hint.value.length, keyboard = hint.keyboard, allowed = hint.allowed)
}
