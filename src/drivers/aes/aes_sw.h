// Software AES implementation for QEMU (no hardware AES engine)
#ifndef AES_SW_H
#define AES_SW_H

#ifdef QEMU

#include <stddef.h>
#include <stdint.h>
#include "aes.h"

void aes_sw_init(void);
int aes_sw(uint32_t op, const void *src, void *dst, size_t len, const void *iv, const void *key);

#endif
#endif