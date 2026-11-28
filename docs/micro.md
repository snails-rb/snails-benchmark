# Microbenchmark: `/up`

`bin/bench` measures the smallest request path: routing, middleware,
controller dispatch, JSON encoding, and the response write. It does not touch a
database, model, view, or job.

## Targets

| target | configuration |
|---|---|
| `baseline` | nginx `return 200 '{"status":"ok"}'` |
| `snails` | one Snails process, one OS worker per server hardware thread |
| `snails-single-worker` | the same app with `SPINEL_WORKERS=1` |
| `rails-default` | Rails single process, three threads (generated default) |
| `rails-cluster` | one Puma worker per server hardware thread × 5 threads, `preload_app!`, jemalloc, bootsnap |
| `snails-no-logging` | `snails` with `SNAILS_LOG_LEVEL=fatal` |
| `rails-default-no-logging` | `rails-default` with `RAILS_LOG_LEVEL=fatal` |
| `rails-cluster-no-logging` | `rails-cluster` with `RAILS_LOG_LEVEL=fatal` |

The cluster configuration is a tuned comparison, not `rails new`'s default. The
generated puma.rb defaults to three threads; five is Puma's default max and is
used here to give the cluster a fair thread budget. Every Rails image keeps the
generated production defaults for jemalloc and bootsnap, and cluster mode uses
`preload_app!`. See `apps/rails-api/README.md` for every difference from
`rails new`.

## Run it

```sh
bin/bench --build
bin/bench --duration 15s --repeat 3
```

The default target list is the eight rows above. `--targets` narrows it,
`--vus` changes the sweep, and `--out` names the result directory. Results are
written under `results/micro/<UTC timestamp>/`. For a headline-only run with
the logging-off profiles:

```sh
bin/bench --targets baseline,snails-no-logging,rails-cluster-no-logging \
  --duration 15s --repeat 3
```

`bin/boottime` and `bin/imagesize` cover this suite's other claims:

```sh
bin/boottime --repeat 5 --out results/micro/<run>-boot
bin/imagesize --out results/micro/<run>-images
```

## What it measures

Use this suite for framework request-path overhead, the process and thread
model, boot, idle memory, and image size. Do not use it for application
performance. The route is a no-op, and the shared HTTP, kernel, Docker port,
and k6 costs are a large share of each request.

## Results

- `results/micro/2026-11-12/` — full sweep after the fairness changes
  (jemalloc, bootsnap, `preload_app!`, three-thread default, and the corrected
  labels). The root README table uses its medians.
- `results/micro/2026-11-12-headline/` — the headline-only run with the three
  logging-off targets.
- `results/micro/2026-11-12-boot/` and `results/micro/2026-11-12-images/` —
  launch/idle memory and image sizes for the current images.
- `results/micro/2026-11-10-*` — the pre-fix run, kept for comparison. Its Rails
  side lacked jemalloc, bootsnap, and preload, and its `rails-default` used five
  threads; do not quote it as the current configuration.

The current launch figures are 9 ms for Snails, 1,008 ms for the three-thread
Rails default, and 1,033 ms for the cluster; idle memory is 13.9, 94.6, and
163.0 MiB. Launch differs by about 110×. Image sizes are 138 MiB and 467 MiB.

## Tracing run

`bin/bench-tracing` measures `GET /up` with tracing off and on. It builds a
temporary copy of the micro app against the core checkout named by `--core` or
`SNAILS_DIR`, so the committed micro image stays on its release pin.

```sh
SNAILS_DIR=<snails checkout> bin/bench-tracing --vus 32 --duration 10s --repeat 3
```

The `on-01` and `on-10` targets use sample rates 0.1 and 1.0 with a local no-op
transport: the run covers span creation, sampling, the buffer, and the scheduler
handoff. It does not cover an external OTLP receiver.

The `results/micro/20261128T084243Z-tracing` run measured, at 32 VUs and three
10-second rounds, off at 40,742 RPS / p95 1.712 ms, on 0.1 at 35,554 RPS /
p95 2.035 ms, and on 1.0 at 30,401 RPS / p95 2.364 ms. The off median is within
noise of the rc.2 off run (`results/micro/20261128T084526Z`: 39,416 RPS /
p95 1.79 ms). RSS after each round was about 40 MiB off and 42–46 MiB on; the
image is 142 MiB. Treat the on percentages as this host's range, not a
cross-host constant.
