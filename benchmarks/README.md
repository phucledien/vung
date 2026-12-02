# Finite explorer and cache benchmark

From the repository root, run the release benchmark on macOS or Linux with Swift 6 and Python 3.9+.

```sh
python3 scripts/benchmark.py > /tmp/vung-benchmark.json
```

The driver builds the CLI in release mode and checks the modal validity oracle (6 reachable states, 18 action edges). Each invocation of `vung benchmark` creates 10, 100 and 1,000 distinct law IDs for the same predicate. The benchmark caches the status value. Application checks cache the whole report.

| Timed phase | Work included |
| --- | --- |
| Cold cache | Explore each obligation and write its status to a new temporary cache. |
| Warm cache | Read those entries in the same process and validate their checksums. |
| Fresh | Explore each obligation again, bypassing the cache. |

The driver discards two warmup processes, then starts 20 measured processes with independent empty result caches. OS file caches can be warm. Each phase timer starts after law and key construction. Per-process wall time, user and system CPU, and peak resident bytes cover all three sizes and phases together. Build time is recorded separately and may be incremental.

The JSON includes the run environment, source revision, base law identity, each sample and nearest-rank p50/p95. These measurements describe the CLI's synthetic workload on a shared host. Solver time, frame delivery, database throughput and larger state graphs need separate workloads.

[Benchmark implementation](../Tools/Sources/VungCLI/Benchmark.swift) · [Historical debug measurement](../docs/VALIDATION.md#synthetic-explorer-benchmark)

## Recorded release run

Apple M1 Pro, macOS 27.0.1, Apple Swift 6.4.2, clean revision `5e1e257`. Each cell gives the p50 / p95 over 20 measured processes in milliseconds. [Raw samples and environment](results/finite-modal-cache-m1-pro.json)

| Obligations | Cold cache | Warm cache | Fresh |
| ---: | ---: | ---: | ---: |
| 10 | 4.60 / 5.36 | 0.99 / 1.06 | 0.83 / 0.87 |
| 100 | 36.82 / 38.83 | 8.23 / 9.02 | 7.53 / 7.80 |
| 1,000 | 369.60 / 403.18 | 81.50 / 86.92 | 75.59 / 81.05 |

For this six-state graph, recomputing all 1,000 obligations took less time at the median than loading their cached statuses. The table excludes key construction in both cases.
