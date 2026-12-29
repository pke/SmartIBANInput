package app.smartiban

/** The compact draft can have a temporary gap while correcting a bank letter. */
fun editorState(compact: String, caret: Int): IbanState {
    val result = analyze(compact, caret)
    return if (result.status == Status.Format) result.copy(value = compact, caret = caret.coerceIn(0, compact.length), expectedLength = masks[compact.take(2)]?.length ?: 0) else result
}

val IbanState.countries: List<String>
    get() = if (value.length == 1 && caret == 1) masks.keys.filter { it.startsWith(value) }.sorted() else emptyList()
