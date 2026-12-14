# Spinel pin comparison, December 2026

Scenario suite (`GET /items/:id`, VU 32, 15s x 3 rounds, logging off) at two spinel revisions on the same framework revision (`1ab9ddec794aaf43c35eaabac82dd61f79b2f208`). The baseline directory holds pin `6885b3227`; the candidate directory holds `1cc130b83` (master HEAD when measured, 2026-12-14).

| Revision | RPS rounds | Median | p95 (median round) | Failed | Peak MiB |
|---|---|---|---|---|---|
| `6885b3227` (baseline) | 28,969 / 28,850 / 29,011 | 28,969 | 2.02 ms | 0.00% | 61-66 |
| `1cc130b83` (candidate) | 26,899 / 26,977 / 26,707 | 26,899 | 2.15 ms | 0.00% | 65-68 |

The candidate median sits 7 percent below the same-day baseline median. Earlier measurements of the previous candidate (`5345bd010`, 2026-12-10/11) showed a median of 26,152 RPS against baseline runs of 30,940 and 31,346 RPS in A-B-A order. A profile at that candidate put UTF-8 validation at 9.56 percent combined self time; the same profile at `1cc130b83` shows no UTF-8 validation symbols in the top ranks. `backtrack_exec` appears at the candidate end instead (1.73 percent self time, outside the top 22 at baseline).

The pin update to `1cc130b83` proceeds on this evidence. The same-day baseline median above is the reference for the next comparison: cross-day baseline values vary by a similar margin (30,940 on 2026-12-10 vs 28,969 today), so later runs should be compared against a baseline measured the same day.

Measurement commands:

```sh
docker build -f snails/Dockerfile.spinel \
  --build-arg SPINEL_REV=1cc130b8382b2e5bb622df89b9db002fdf837b51 \
  -t ghcr.io/snails-rb/spinel:1cc130b83 snails

bin/bench-scenario --targets snails --vus 32 --duration 15s --repeat 3 \
  --build --out <dir>
```

The benchmark app was moved to the current `test/` layout for these runs and restored afterwards; the app pins differ only in `SPINEL_REV` between the two directories.
