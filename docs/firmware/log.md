# Firmware log

dated, newest on top. same job as the [schematic build log](../build-log.md).

read the top entry and you're back in it.

## 2026-11-19 - updates over the links, and the relay SM

- **The tree stays put.** it only rescans when a neighbour actually comes or goes (`CHANGED` up to the central, 50 ms debounce), which [updates](updates.md) needed so the routes don't move under an image halfway through.
- **[Update mode](updates.md#select):** core 0 drops the executor and runs a loop purely from RAM, erases U3 and programs it straight off the links, CRC-32 at the end. dry run 512 KB at 216 KB/s, for real 160 KB in 1.36 s (~117 KB/s) tile to tile.
- **`update.py` does every tile from the pc**, furthest first, the central just relays (`RELAY` over USB) and goes last through picotool. 165 KB in ~~2.3~~ 0.41 s a tile (~395 KB/s) with 2 windows in flight and the central's key scan off for the transfer, the scan was hogging the executor and letting one USB packet in a pass. every CRC checked with `v` after it reboots, `--check-last` for a build that changes COORD / HERE. stranded tile 4 once with an off by one byte START, `./update.py abort` got it out with no cable.
- **`up` not seeing the others after the central rebooted** was the scan epoch starting at 0 every boot. the first scan was epoch 1 again, and tile 4 still had epoch 1 from the last boot so it dropped the COORD as a dupe. random start now, 8/8 reboots find both (was 1/4).
- **vo-fw has no links at all,** so it can't take an update and `update.py vo_fw.uf2` would strand every tile it reached. hwtest is the only thing that goes on them for now. **Decision:** vo-fw is the real firmware, it gets the link stack, hwtest stays the test bench.
- **[Relay SM](intertile-comms.md#relay-sm-measured) works,** `hop` on PIO2 with tile 4 echoing tile 2's bits back mid bit. 106 ns round trip sampling mid bit, so ~80 ns a hop, and 3000/3000 stress frames came back clean. the first try lost every single one to a `[14]` left on the stop bit.
- **Mux settle 15 -> 4 µs, scan 317 -> 164 µs.** 15 was carried over from the C firmware with no reason. swept it with `settle` / `mux` in hwtest: at rest nothing moves down to 0, a held key on mux 0 (reads down when pressed, ~0.9 V falling step into it) was fine at 2 and ~190 counts short at 1. mixed magnet directions can make a ~1.8 V step, hence 4. magnets all one way (reads down) is the plan. `update.py` with keys on 80 -> 142 KB/s.
- **Key scan awaiting its settles** got tried and dropped. USB gets in between (keys on, 80 -> 327 KB/s) but a scan pass goes ~400 -> ~550-800 µs idle, and the 1 ms frame decides where the scan sits anyway. hwtest `s` shows the pass period now.
- **`v` doesn't freeze the tile anymore,** the image CRC yields every KB and gets kept after the first one. worst gap 53 ms -> ~1 ms.
- **Update mode times out,** 10 s of nothing for it and it does what ABORT does. a stalled dry run came back at 10.3 s.
- **The 1 in 256 epoch repeat** after a central reboot is still there, undecided if it's worth a wire change.
- **vo-fw has links now.** `link_core::start` brings core 1 and the 8 uarts up from the lib, vo-fw shows up in the grid and took an update over the link (hwtest's `up 4 self w` wrote itself into it, CRC ok). a QUERY while not updating gets the image size and CRC back (state IDLE), on both firmwares.
- **Raw HID is the pc channel,** like VIA / Wooting do it. vendor page 0xFF56, 64 B reports, command byte first: VERSION, GRID, RELAY, BOOTSEL, and update acks come back as ACK reports. same `host` task on vo-fw and hwtest, all of it works through `/dev/hidraw` (needs `70-voided-oblivion.rules`). ~3.5 s a tile for updates once `update.py` moves over (one 64 B report a ms), fast enough.

**Next:** `update.py` onto raw HID. then the link stack into vo-fw is done enough. pick the [1 ms frame details](intertile-comms.md#the-1-ms-frame-the-details-draft-nothing-picked) (where the ms comes from, SYNC, windows, who flips the relay SM's modes), then the relay SM as the real tx program. multi hop updates once a 3rd tile is on the chain.

---

## 2026-11-15 - core 1, actually cycle planned

- **[core 1 loop](intertile-comms.md#core-1-loop) is in the lib now, `link_core.rs`.** rx through DMA rings, a pass every 600 cycles off the DWT counter, the same 3 steps every pass, zero copy slots, and tree routing learned off `HERE`.
- **Grid, remote and canvas moved to core 0** on `send` / `recv`, the dedupe tables and most of the core to core atomics are gone with them.
- **Idle pass 625 -> ~230 cycles**, worst ~550 under 2 way stress and 0 late. rx went 60 -> 45 -> ~10 cycles a payload byte, the [budget](intertile-comms.md#budget) has the real numbers and how.
- **Bad apple on all 4, 0 bad frames anywhere.** yesterday the bottom 2 lost most of theirs.
- **Bit relay over byte** for upstream, the relay SM was a bit relay all along. own CRC table in RAM, the `crc` crate is gone.

**Next:** the relay SM on a 2 tile chain, measure the hop.

---

## 2026-11-14 - hwtest, 4 tiles talking

`hwtest` is a second binary in the fw repo that pokes every bit of hardware from a console, written so it can turn into the real firmware later.

- **Single tile all checks out:** keys (noise worst 14 vs deadband 16), PD (9 V contract on port 2), +5VP (waits on `BS+ SRC`, `force` to skip), edge gates with the neighbour check, all 30 LEDs. also *very* important pride flag modes.
- **Links work at 9.375 M.** two way stress, 41k frames, 0 bad 0 lost. ping RTT ~30 µs.
- **Core 1 is a plain loop in RAM, no executor.** async on core 1 kept losing the PIO wakes, then flash XIP misses stalled it. worst pass 48 -> 6 µs once `link_core` and the CRC table moved to RAM.
- **The real budget is the rx buffer**, 9 bytes, ~9.6 µs. a pass longer than that drops bytes.
- **Tile ids off the OTP chip id**, mapped to the number written on each board. USB serial is that number now, so `/dev/serial/by-id` has one per tile.
- **Discovery (`COORD` / `HERE`)** places all 4 with their rotation, `walk` lights every key across the grid in reading order ヽ(＊＞∇＜)ﾉ, and `t 4 status` runs a command on another tile.
- **Still open:** replies still stall core 1 ~45 µs (memcpy lives in flash), `up` is manual till everything goes through one USB port, and the relay SM from [intertile comms](intertile-comms.md#relaying) is the plan for the scheduled frames.

**Next:** relay SM on a 2 tile chain, measure the hop.

---

## 2026-09-28: platform picked: Rust

picked [Rust (embassy-rp)](platform.md#decision), after writing test firmware in both.

language preference was never a gate.

the last entry called it "gate 6".

it's the tiebreak.

re-weighted the table (secure boot and 'from scratch' down to 2): A 286 / B 248 / C 190 of 310.

SK9822 colour order is BGR, verified on the board.

LED SPI at 800 kHz makes every loop >1 ms (~1.3 ms per frame) and EC20 is good to 15 MHz.

R13 (the FLASH2_SS pull-up) left DNP while U4/R11/C22 got populated and cold boot is fine but a warm reset after firmware drives GPIO19 would select U4 during boot so hand-fit a 10k.

### Next

PIO UART loopback at 9.375 M in Rust on one tile.

## 2026-09-06: section created, nothing written yet

Skeletoned the firmware section out before writing any code, on the theory that the board already dictates most of this and it's cheaper to collect it now than to find it one brownout at a time.

Pulled the pin assignment together into a [pin map](pin-map.md), and the same pins grouped by function into a [truth table](truth-table.md): what each state actually means at the other end.

The hardware pages stay the source of truth. These are a summary and summaries drift.

The pin map needed reconstructing from three sources and none of them is currently right on its own.

- [pin-budget](../design-choices/pin-budget.md#a-starting-assignment) and [checklist section 9](../schematic-checklist.md) both predate the second I$^2$C bus, the submodule control pins and the current-sense cut
- section 9's "spare" list still names pins that are assigned
- the reviews filled in GPIO33/36/37 from the raw files

The netlist is the only authority: the corner->physical-corner mapping and the `PD EN` side order still need reading off it.

Three things are contested and would produce silently wrong firmware:

- CC crossed vs straight (docs say crossed, two reviews say straight with netlist evidence)
- the SK9822 colour order (the datasheet contradicts itself in one revision)
- whether the [C1 fix](../schematic-design/power.md#revisit-2026-08-20-the-first-handoff-kills-bs-and-the-fix-is-moving-vin-to-vbus) landed before the boards were ordered

That last one gates every PD milestone: if it didn't land the board is 5 V-only and there's nothing to test against.

Drafted the [platform decision](platform.md).

QMK and ZMK both fail on gates rather than on scores (fixed build-time split topology and no PD concept), so the real field is Pico SDK + TinyUSB, Rust/embassy, or bare Zephyr.

Table says Pico SDK at 88 %, and the sensitivity check says nothing *inside* the table flips it.

What flips it is **gate 6, whether the co-writer works in C**: which is a gate, not a row, and isn't mine to answer.

Found one thing that needs deciding before any code.

The docs say the master "updates the HID descriptors" when a pointing submodule appears. That isn't possible after enumeration: it means a re-enumerate mid-use every time someone plugs in a knob.

Fix is to declare a composite device up front and just not send reports for absent hardware. Cheap now, expensive later.

Also noted: 1000 Hz is the *ceiling* here, not a target. RP2350 USB is full-speed and FS HID's minimum interval is 1 ms.

Next: settle gate 6, then confirm the C1 fix status against the ordered gerbers, then a single-tile bring-up firmware (no mesh, no PD) that can actually answer the bench list on the [truth table](truth-table.md).

Back to [firmware index](index.md)
