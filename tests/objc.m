#import <Foundation/Foundation.h>
#include "smartiban.h"
#include <string.h>

int main(void) {
    @autoreleasepool {
        NSString *text = @"gb82 west 1234 5698 7654 32";
        const char *utf8 = text.UTF8String;
        iban_state result;
        iban_analyze_at(utf8, strlen(utf8), 7, &result);
        if (result.status != IBAN_VALID || result.keyboard != IBAN_ALPHA ||
            strcmp(result.value, "GB82WEST12345698765432")) return 1;
        iban_analyze_at(utf8, strlen(utf8), 12, &result);
        if (result.keyboard != IBAN_NUMERIC) return 2;
    }
    return 0;
}
