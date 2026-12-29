# Nova Kernel — Custom Linux Kernel for Xiaomi `miatoll` (SM7125)

Precision-tuned **`Image.gz`-only Zero-DTB** Linux `4.14.357` kernel (`5.15.207` UTS) for Xiaomi Snapdragon 720G (`miatoll`: `curtana`, `curtana_in_rf`, `joyeuse`, `excalibur`, `gram`), engineered for **anti-aging multitasking, instant UI/GPU responsiveness, universal haptics, thermal stability, kernel security hardening, and daily battery efficiency**.

[![Releases](https://img.shields.io/github/v/release/dre698/Nova-Kernel?label=Latest%20Release&style=flat-square)](https://github.com/dre698/Nova-Kernel/releases)
[![Build Status](https://img.shields.io/github/actions/workflow/status/dre698/Nova-Kernel/build-kernel.yml?branch=main&label=CI%20Build&style=flat-square)](https://github.com/dre698/Nova-Kernel/actions/workflows/build-kernel.yml)

---

## Supported Devices & Compatibility

| Item | Details |
|---|---|
| **Platform** | Qualcomm SM7125 (`atoll` / Snapdragon 720G) |
| **Devices** | `curtana`, `curtana_in_rf`, `joyeuse`, `excalibur`, `gram` (`miatoll`) |
| **Android Versions** | Android 11 – Android 17 (AOSP Linux 4.14 OSS Vendor; not for MIUI/HyperOS) |
| **Kernel Base** | Linux `4.14.357` (`5.15.207-Nova` UTS · Zero-DTB `Image.gz`-only) |
| **Root & Flavors** | **`NadekoSU`** (`SUSFS` + `NoMount`) or **`Vanilla`** (Non-KSU / Magisk OK) |

---

* **NadekoSU Manager APK:** attached to each [release](https://github.com/dre698/Nova-Kernel/releases).

---

## Architecture & Engineering Highlights

1. **Zero-DTB Universal Architecture (`Image.gz`-only)**
   * Preserves every ROM's stock `dtb` and `dtbo` untouched across AOSP 11–17 builds via pure-C runtime overrides — auto-detecting `freq-energy-model`, `extcon`/`dwc3` probe-defer safety, and an idle-silent **`+1.5°C` `quiet-therm-step` skin & charging thermal fallback** (compatible with both `33W PPS` and `18W QC` chargers).
2. **`M4a-Hardened` Anti-Aging Memory & `5 GiB` zRAM**
   * Two-pass `oom_score_adj`-aware reclaim (`mm/vmscan.c`, `mm/memcontrol.h`) keeps foreground/UI cgroups (`SystemUI`, `Launcher3`, IME) resident while draining empty/stale `uid_*` cgroups — hardened with direct-reclaim Pass-1 bypass, Pass-1 slab priority freeze, `WMARK_LOW` bail-out, `PGREFILL` abort, `protect_has_eligible`, exact TTL tracking, and `DEFAULT_WATERMARK_SCALE_FACTOR = 125`.
   * Pure-kernel `5 GiB` LZ4 `zram0` floor on `>= 5 GiB` RAM devices (`4 GiB` devices untouched) with bounded `zs_shrinker_scan()` (`__zs_compact_pool`), `CONFIG_ZRAM_WRITEBACK=y`, `CONFIG_CRYPTO_ZSTD=y`, unlocked MGLRU (`vm_swappiness = 100`, `lru_gen/min_ttl_ms = 2000`), `vfs_cache_pressure = 60`, and `pageblock_order` (`order-3`) budgeted proactive compaction with cursor persistence and `WMARK_HIGH` yield gating.
3. **Adreno 618 `G4a-Hardened` GPU & On-Demand `DDR 2133 MHz`**
   * Adds `G4a-Hardened` `267 → 355 MHz` valley-escape assist in `msm-adreno-tz` eliminating idle-to-burst ramp lag (`T7` GPU ramp `503 ms → ~102 ms`) while retaining the `MIN_BUSY` idle-latch fix (`98.1%` idle residency `<= 270 MHz`) and stock Qualcomm GMU `qcom,no-nap;` (hardware IFPC).
   * Sets `750 MHz` default bus vote to `11` (`DDR 1804 MHz`) with `bus-max = 12` (`DDR 2133 MHz`, `8137 MiB/s`) unlocked on demand for heavy gaming; exposes read-only RPMh voltage tables at `/sys/class/kgsl/kgsl-3d0/flowx_arc`.
4. **Universal Haptics (`AW8624` & `DRV2624`)**
   * `AW8624`: fast-path I2C register cache, `500 ms` warm-standby, `+7%` calibrated gain tiers, `SYSCTRL`/`SYSINTM` warm-idle UVLO IRQ elimination, and restored `40 ms` `CLICK` tail.
   * `DRV2624`: timing, race, diagnostic/reload, RTP replay/concurrency fixes, and shared `drv2624_scale_gain` helper.
5. **Charging, Deep Sleep `s2idle` & Hardened Runtime Integrity**
   * `SMB5` `BATT_CHG_DISABLE_VOTER` coexistence fix and `33W PPS` `CP_DISABLE` C2 deep-idle gap fix, paired with `smp2p_sleepstate` `AWAKE_BIT` notification and `smb1398` wakeup-storm guards during `s2idle`.
   * `CONFIG_ARM64_LSE_ATOMICS=y` (ThinLTO-safe), guard-paged `CONFIG_VMAP_STACK=y`, and full upstream security/audit hardening (`AUDITSYSCALL=y`, `HARDEN_BRANCH_PREDICTOR=y`, `SLAB_FREELIST_HARDENED=y`, `SLAB_FREELIST_RANDOM=y`, `HARDENED_USERCOPY=y`, `BUG_ON_DATA_CORRUPTION=y`, `DEBUG_KERNEL=y`, `FTRACE=y`, `BPF_EVENTS=y`).
6. **A/B-Validated EAS PELT Scheduler Defaults & Uclamp Fix**
   * Defaults to `sched_bore = 0` (`BORE 5.1.0` with `PF_KSWAPD` exemption stays compiled in with `unlikely(sched_bore)` hints and runtime sysctl toggle), `sched_autogroup_enabled = 0`, EAS PELT (8 ms halflife) migration margins **`55% / 45%`** (`sched_util_clamp_min_rt_default = 384`), Silver `down_rate_limit_us = 8000` µs (`Gold = 30000` µs), and fixed child cgroup `alloc_uclamp_sched_group()`.

---

## Runtime Controls

| Node | Values | Description |
|---|---|---|
| `/proc/sys/kernel/sched_bore` | `0` / `1` *(default: `0`)* | Toggle BORE 5.1.0 burst-oriented scheduling at runtime. |
| `/proc/sys/kernel/sched_bore_exempt_kswapd` | `0` / `1` *(default: `1`)* | Toggle `PF_KSWAPD` (`kswapd0`) burst-penalty exemption. |
| `/sys/class/kgsl/kgsl-3d0/flowx_arc` | Read-only | Inspect RPMh `gfx.lvl`, `cx.lvl`, and `mx.lvl` VLVL tables. |

---

## Installation & Module Compatibility

1. Reboot to Recovery (OrangeFox / TWRP).
2. *(Recommended)* Create manual backups of `boot` and `dtbo` — AnyKernel3 also creates an automatic pre-Nova backup of `boot` to `/sdcard/backup_boot_pre_nova.img` when `/data` is mounted (replacing 0-byte preexisting files and skipping overwrites on Nova-to-Nova upgrades).
3. Flash `Nova-miatoll-NadekoSU.zip` (or `-Vanilla.zip` for Magisk / unrooted ROMs; Zero-DTB **`Image.gz`-only**, preserving ROM `dtb` & `dtbo` untouched) and reboot.
   * *Coming from `Flow 2.0` / `2.1`?* Restore your ROM's stock `boot.img` first, then flash Nova.

---

## Disclaimer (DWYOR — Do With Your Own Risk)

> **DWYOR — Do With Your Own Risk.**  
> Custom kernels modify low-level hardware scheduling, thermal, power, and memory behavior. Device silicon variance and ROM differences always exist. Always verify compatibility with your ROM/setup and keep verified Recovery backups of your `boot`, `dtbo`, and important data before flashing. The maintainer assumes no liability for bootloops, data loss, hardware damage, or Play Integrity / banking changes.

---

## Credits & License

* **Upstream Kernel Lineage:** **Sixfaced** ([`NothingNormal`](https://github.com/NothingNormal) / `rkmandilwar-rgb`) & **BlackHole** (`kim_chi_96` / `arshad-jamil33`) — full git commit history preserved
* **Kernel & Platform Base:** Linux Kernel contributors & Qualcomm CAF / LineageOS `msm-4.14` (`atoll` / `miatoll`)
* **Base:** [Flow Kernel](https://github.com/bagaasadit/Flow-Kernel) by bagaasadit
* **Root & Hiding:** [NadekoSU](https://github.com/dre698/NadekoSU) & SUSFS contributors
* **Toolchain, Packaging & Subsystems:** Neutron Toolchains, `osm0sis` (`AnyKernel3`), Masahito Suzuki (`firelzrd` — BORE Scheduler), and upstream MGLRU / BBRv3 / `BLK_WBT` authors
* **AI Engineering Partner:** **Google Gemini** (Antigravity) — telemetry analysis, A/B validation, kernel/subsystem debugging, and documentation
* **License:** GNU General Public License v2.0 (**GPLv2**) — see [COPYING](COPYING).
