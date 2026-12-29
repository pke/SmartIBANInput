#include "smartiban.h"
#include <string.h>

static const struct { char code[3], mask[35]; } formats[] = {
#include "masks.inc"
};
static const char digits[] = "0123456789";
static const char letters[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZ";

static int checksum(const char *v, size_t n) {
    int check = (v[2]-'0')*10 + v[3]-'0';
    if (check < 2 || check > 98) return 0;
    int remainder = 0;
    for (size_t i=0; i<n; ++i) {
        char c = v[(i+4)%n];
        remainder = (c <= '9' ? remainder*10+c-'0' : remainder*100+c-'A'+10) % 97;
    }
    return remainder == 1;
}

void iban_analyze(const char *text, size_t size, iban_state *out) {
    *out = (iban_state){0};
    if (!text && size) return;
    iban_state s = {0};
    size_t n = 0, display = 0;
    for (size_t i=0; i<size; ++i) {
        unsigned char c = text[i];
        if (c == ' ') continue;
        if (c == 0xc2 && i+1 < size && (unsigned char)text[i+1] == 0xa0) {
            ++i;
            continue;
        }
        if (c >= 'a' && c <= 'z') c -= 'a'-'A';
        if (n >= 34 || !((c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9'))) return;
        if (n && n%4 == 0) s.formatted[display++] = ' ';
        s.formatted[display++] = s.value[n++] = (char)c;
    }

    const char *mask = NULL;
    size_t count = 0;
    for (size_t i=0; i<sizeof formats/sizeof *formats; ++i) {
        if (memcmp(formats[i].code,s.value,n<2?n:2)) continue;
        mask = formats[i].mask;
        if (n >= 2) break;
        char next = formats[i].code[n];
        if (!strchr(s.allowed,next)) s.allowed[count++] = next;
    }
    if (!mask) return;
    s.status = IBAN_INCOMPLETE;
    if (n < 2) {
        s.keyboard = IBAN_ALPHA;
    } else {
        s.expected_length = (unsigned char)strlen(mask);
        if (n > s.expected_length) return;
        for (size_t i=2; i<n; ++i) {
            if ((mask[i]=='n' && s.value[i]>'9') || (mask[i]=='a' && s.value[i]<'A')) return;
        }
        switch (mask[n]) {
        case 'n': s.keyboard=IBAN_NUMERIC; strcpy(s.allowed,digits); break;
        case 'a': s.keyboard=IBAN_ALPHA; strcpy(s.allowed,letters); break;
        case 'c': s.keyboard=IBAN_ALPHANUMERIC; strcpy(s.allowed,digits); strcat(s.allowed,letters); break;
        default: s.status=checksum(s.value,n) ? IBAN_VALID : IBAN_CHECKSUM;
        }
    }
    *out = s;
}

void iban_analyze_at(const char *text, size_t size, size_t caret, iban_state *out) {
    iban_analyze(text, size, out);
    if (out->status == IBAN_FORMAT || caret >= size) return;
    iban_state prefix;
    iban_analyze(text, caret, &prefix);
    out->keyboard = prefix.keyboard;
    memcpy(out->allowed, prefix.allowed, sizeof out->allowed);
}
