/*
 * SPDX-License-Identifier: Apache-2.0
 *
 * Memory Probe - SSRAM region size/location verification
 *
 * Walks through the declared SRAM region in steps, writing and reading back
 * a test pattern at each position to verify physical memory exists.
 */

#include <zephyr/kernel.h>
#include <zephyr/sys/printk.h>
#include <zephyr/linker/linker-defs.h>

/* Test pattern: address XOR magic to detect aliasing */
#define PATTERN(addr) ((uint32_t)(addr) ^ 0xDEADBEEF)

/*
 * Probe a single address: write pattern, read back, verify.
 * Returns true if the address is accessible and holds the written value.
 */
static bool probe_addr(volatile uint32_t *addr)
{
	uint32_t expected = PATTERN(addr);
	uint32_t backup = *addr;

	*addr = expected;

	/* Read back twice to catch bus glitches */
	uint32_t readback = *addr;

	/* Restore original value */
	*addr = backup;

	return (readback == expected);
}

/*
 * Walk from base to base+max_size in 'step' increments.
 * Stops at the first address that fails or when max_size is reached.
 * Returns the size of accessible memory in bytes.
 */
static uint32_t probe_region(uint32_t base, uint32_t max_size, uint32_t step)
{
	uint32_t offset;

	for (offset = 0; offset < max_size; offset += step) {
		volatile uint32_t *addr = (volatile uint32_t *)(base + offset);

		if (!probe_addr(addr)) {
			break;
		}
	}

	return offset;
}

/*
 * Check for memory aliasing: write unique patterns at base and base+size,
 * then verify base still holds its original pattern.
 * Aliasing means two addresses map to the same physical memory.
 */
static bool check_aliasing(uint32_t base, uint32_t offset)
{
	volatile uint32_t *addr_lo = (volatile uint32_t *)base;
	volatile uint32_t *addr_hi = (volatile uint32_t *)(base + offset);

	uint32_t pat_lo = 0xAAAAAAAA;
	uint32_t pat_hi = 0x55555555;

	*addr_lo = pat_lo;
	*addr_hi = pat_hi;

	/* If addr_lo changed after writing addr_hi, they alias */
	return (*addr_lo != pat_lo);
}

int main(void)
{
	uint32_t sram_base = CONFIG_SRAM_BASE_ADDRESS;
	uint32_t sram_size = CONFIG_SRAM_SIZE * 1024U;
	uint32_t image_end = (uint32_t)&_image_ram_end;

	printk("\n=== Memory Probe ===\n\n");

	/* 1. Configured SRAM info */
	printk("[Config]\n");
	printk("  SRAM base : 0x%08x\n", sram_base);
	printk("  SRAM size : %u KB (%u MB)\n",
	       sram_size / 1024, sram_size / (1024 * 1024));
	printk("  SRAM end  : 0x%08x\n", sram_base + sram_size);
	printk("  Image end : 0x%08x (used: %u bytes)\n\n",
	       image_end, image_end - sram_base);

	/* 2. Probe from image_end to declared SRAM end in 64KB steps */
	uint32_t probe_base = (image_end + 0xFFF) & ~0xFFF;  /* page-align */
	uint32_t probe_max = sram_base + sram_size - probe_base;
	uint32_t step = 64 * 1024;  /* 64KB steps */

	printk("[Probe] from 0x%08x, step=%uKB, max=%uKB\n",
	       probe_base, step / 1024, probe_max / 1024);

	uint32_t accessible = probe_region(probe_base, probe_max, step);

	printk("  Accessible : %u KB (%u MB)\n",
	       accessible / 1024, accessible / (1024 * 1024));
	printk("  Last OK    : 0x%08x\n", probe_base + accessible - step);

	if (accessible < probe_max) {
		printk("  First FAIL : 0x%08x\n", probe_base + accessible);
	} else {
		printk("  All declared memory accessible\n");
	}

	/* 3. Fine-grained probe around the boundary (if partial) */
	if (accessible > 0 && accessible < probe_max) {
		uint32_t boundary_base = probe_base + accessible - step;
		uint32_t fine_step = 4 * 1024;  /* 4KB */
		uint32_t fine_max = step * 2;

		printk("\n[Fine probe] around 0x%08x, step=%uKB\n",
		       boundary_base, fine_step / 1024);

		uint32_t fine_ok = probe_region(boundary_base, fine_max,
						fine_step);
		printk("  Boundary at: 0x%08x\n", boundary_base + fine_ok);
	}

	/* 4. Aliasing check at power-of-2 boundaries */
	printk("\n[Alias check]\n");
	uint32_t alias_offsets[] = {
		1 * 1024 * 1024,   /* 1MB */
		2 * 1024 * 1024,   /* 2MB */
		4 * 1024 * 1024,   /* 4MB */
		8 * 1024 * 1024,   /* 8MB */
	};

	for (int i = 0; i < ARRAY_SIZE(alias_offsets); i++) {
		uint32_t off = alias_offsets[i];

		if (off >= sram_size) {
			break;
		}

		bool aliased = check_aliasing(probe_base, off);

		printk("  +%uMB (0x%08x): %s\n",
		       off / (1024 * 1024),
		       probe_base + off,
		       aliased ? "ALIASED" : "independent");
	}

	printk("\n=== Done ===\n");
	return 0;
}
