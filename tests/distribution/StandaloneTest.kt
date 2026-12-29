package app.smartiban

import kotlin.test.Test
import kotlin.test.assertEquals

class StandaloneTest {
    @Test fun edits() {
        javaClass.getResourceAsStream("/edits.tsv")!!.bufferedReader().useLines { rows ->
            rows.forEach { row ->
                val v = row.split('\t')
                val start = v[1].toInt()
                val end = v[2].toInt()
                val change = replacement(v[0], start, end, v[3])
                val value = v[0].replaceRange(start, end, change)
                val caret = if (value == v[0]) start else start + change.length
                assertEquals(v.drop(4), listOf(value, caret.toString(), editorState(value, caret).valid.toString()), row)
            }
        }
    }

    @Test fun vectors() {
        javaClass.getResourceAsStream("/vectors.tsv")!!.bufferedReader().useLines { rows ->
            rows.forEach { row ->
                val v = row.split('\t')
                val s = analyze(v[0], v[1].toInt())
                assertEquals(v.drop(3), listOf(s.status.ordinal.toString(),
                    ((s.keyboard?.ordinal ?: -1)+1).toString(), s.expectedLength.toString(),
                    s.value, s.formatted, s.allowed), row)
            }
        }
    }
}
