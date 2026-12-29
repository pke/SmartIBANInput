#ifndef SMARTIBAN_H
#define SMARTIBAN_H
#include <stddef.h>
#ifdef __cplusplus
extern "C" {
#endif
enum iban_status { IBAN_FORMAT, IBAN_INCOMPLETE, IBAN_CHECKSUM, IBAN_VALID };
enum iban_keyboard { IBAN_NONE, IBAN_ALPHA, IBAN_NUMERIC, IBAN_ALPHANUMERIC };
typedef struct {
    unsigned char status, keyboard, expected_length;
    char value[35], formatted[43], allowed[37];
} iban_state;
/* Sized UTF-8 input. Always supply a distinct writable output. */
/* caret is a UTF-8 byte offset into text. */
void iban_analyze_at(const char *text, size_t size, size_t caret, iban_state *out);
void iban_analyze(const char *text, size_t size, iban_state *out);
#ifdef __cplusplus
}
#endif
#endif
