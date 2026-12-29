#pragma once
#include "smartiban.h"
#include <string_view>
namespace smartiban {
inline iban_state analyze(std::string_view text, size_t caret = std::string_view::npos) noexcept {
    iban_state state{};
    iban_analyze_at(text.data(), text.size(), caret == std::string_view::npos ? text.size() : caret, &state);
    return state;
}
}
