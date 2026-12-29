#include "smartiban.hpp"
#include <cassert>
int main() {
    assert(smartiban::analyze("GB82 WEST 1234 5698 7654 32", 7).keyboard == IBAN_ALPHA);
    auto s = smartiban::analyze("GB82 west");
    assert(s.keyboard == IBAN_NUMERIC);
    assert(s.expected_length == 22);
    assert(smartiban::analyze("DE89370400440532013000").status == IBAN_VALID);
    assert(smartiban::analyze(std::string_view("DE\0",3)).status == IBAN_FORMAT);
}
