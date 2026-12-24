#ifndef _COMPAT_ASM_SIMD_H
#define _COMPAT_ASM_SIMD_H

static __must_check inline bool may_use_simd(void)
{
#if defined(CONFIG_ARM64) && defined(CONFIG_KERNEL_MODE_NEON)
	return true;
#else
	return false;
#endif
}

#endif
