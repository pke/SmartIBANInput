#include "smartiban.h"
#include <assert.h>
#include <string.h>

static const struct {
    const char *text;
    size_t size, caret;
    int status, keyboard, length;
    const char *value, *formatted, *allowed;
} rows[] = {
#include "cases.inc"
};

int main(void) {
    for (size_t i = 0; i < sizeof rows / sizeof *rows; ++i) {
#ifdef __cplusplus
        auto s = smartiban::analyze(std::string_view(rows[i].text, rows[i].size), rows[i].caret);
#else
        iban_state s;
        iban_analyze_at(rows[i].text, rows[i].size, rows[i].caret, &s);
#endif
        assert(s.status == rows[i].status && s.keyboard == rows[i].keyboard);
        assert(s.expected_length == rows[i].length);
        assert(!strcmp(s.value, rows[i].value) && !strcmp(s.formatted, rows[i].formatted));
        assert(!strcmp(s.allowed, rows[i].allowed));
    }
}
