#include "smartiban.h"
#include <assert.h>
#include <string.h>
static iban_state read_input(const char *s) {
    iban_state state;
    iban_analyze(s, strlen(s), &state);
    return state;
}
int main(void) {
    const char *british = "GB82 WEST 1234 5698 7654 32";
    iban_state middle;
    iban_analyze_at(british, strlen(british), 6, &middle);
    assert(middle.status == IBAN_VALID && middle.keyboard == IBAN_ALPHA);
    iban_analyze_at(british, strlen(british), 10, &middle);
    assert(middle.status == IBAN_VALID && middle.keyboard == IBAN_NUMERIC);
    assert(!strcmp(read_input(" d").allowed, "EJKO"));
    assert(read_input("GB82").keyboard == IBAN_ALPHA);
    assert(read_input("GB82west").keyboard == IBAN_NUMERIC);
    assert(read_input("FR142004101005").keyboard == IBAN_ALPHANUMERIC);
    assert(read_input("de89 370400440532013001").status == IBAN_CHECKSUM);
    assert(!strcmp(read_input("de89 3704").formatted,"DE89 3704"));
    assert(read_input("GB821").status == IBAN_FORMAT);
    assert(read_input("US").status == IBAN_FORMAT);
    assert(read_input("DE８").status == IBAN_FORMAT);
    iban_state s;
    iban_analyze("DE\0",3,&s);
    assert(s.status == IBAN_FORMAT);
    const char *examples[] = {
#include "examples.inc"
    };
    for(size_t i=0;i<sizeof examples/sizeof *examples;i++){
        const char *v=examples[i];
        for(size_t n=0;n<strlen(v);n++){
            iban_analyze(v,n,&s);
            assert(s.status==IBAN_INCOMPLETE && strchr(s.allowed,v[n]));
            if(n>=2) assert(s.expected_length==strlen(v));
        }
        assert(read_input(v).status==IBAN_VALID);
        assert(read_input(v).keyboard==IBAN_NONE);
        iban_analyze(v,strlen(v)+1,&s);
        assert(s.status==IBAN_FORMAT);
    }
}
