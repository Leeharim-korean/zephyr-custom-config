/*
 * SPDX-License-Identifier: Apache-2.0
 *
 * CPU Benchmark - Fixed iteration count, no sleep/WFI.
 * Execution time scales with CPU clock frequency.
 */

#include <zephyr/kernel.h>
#include <zephyr/logging/log.h>

LOG_MODULE_REGISTER(cpu_bench);

#define ITERATIONS 100000000U  /* 1억 회 */

volatile uint32_t result;

int main(void)
{
	uint32_t sum = 0;

	printk("CPU Bench: %u iterations\n", ITERATIONS);

	int64_t start_ms = k_uptime_get();
	uint32_t start_cyc = k_cycle_get_32();

	for (uint32_t i = 0; i < ITERATIONS; i++) {
		sum += i;
	}

	uint32_t end_cyc = k_cycle_get_32();
	int64_t end_ms = k_uptime_get();

	result = sum; /* 컴파일러 최적화 방지 */

	uint32_t elapsed_cyc = end_cyc - start_cyc;
	int64_t elapsed_ms = end_ms - start_ms;

	LOG_INF("result: 0x%08x", result);
	LOG_INF("elapsed: %lld ms (%u cycles)", elapsed_ms, elapsed_cyc);
	LOG_INF("cycles/iter: %u", elapsed_cyc / ITERATIONS);
	LOG_INF("done");

	return 0;
}
