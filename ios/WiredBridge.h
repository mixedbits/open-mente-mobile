#include <stddef.h>
#include <stdint.h>
#include <stdbool.h>
size_t om_usb_snapshot(const uint8_t *cert, size_t length, const uint8_t *seed, uint8_t *output, size_t capacity);
bool om_usb_active(void);
