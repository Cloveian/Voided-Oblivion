# Firmware log

## 2026-12-18: static lights, and they dim

the gradient's gone as the default, the leds boot into `l keys` now: every key its type's pastel colour (the same hues as `l grad hues`, worked out once in the lib so a keyboard only build gets them too), half bright at rest and full at the bottom of a press.

the whole board fades to 20% over ~1 s after 30 s with no key down anywhere, and comes straight back on a press.

the central decides it off every tile's `KEYS` and it rides the top bit of the frame number in every SYNC (nothing read the frame number), so a press on any tile wakes all of them the next frame. a tile with no frames coming goes off its own keys.

---

## 2026-12-09: the drops were core 0

with 4 tiles in a row `ln` said core 1 was over its 600 cycles and dropping frames, so the plan was the windows and the relay SM.

splitting `DROPPED` by cause said otherwise: on the central it was `make`, core 1 couldn't get a slot to make SYNC in, 62 missing frames in 2 min.

every `KEYS` that comes in sits in a slot till core 0 copies it out, and `link_task` was going up to 13 ms without looking.

`tr` (embassy's trace hooks, longest poll per task) pointed straight at `paint_task`, 5.8 ms polls.

the gradient was 2.8 ms of every 1 ms paint, libm's `powf` and `sinf` go through f64 and the FPU only does f32, a few thousand cycles a call and 5 a key.

a gamma table and a smoothstep wave instead, draw 2.8 ms -> ~0.6 ms, other tasks hogging core 0 13 ms -> 2.4 ms, 0 drops in 90 s.

the key curve did the same thing, 2 `powf` a frame for every held key, it's a 201 entry table now (every 0.01 mm).

core 1 also keeps 2 slots back for SYNC and `KEYS` now, so they go out however far behind core 0 is. late passes on core 1 mostly don't matter, rx goes into the DMA rings (~270 us of runway) and a gap mid frame is fine for a uart.

on the central the `KEYS` still sat in their slots till `link_task` got to them, ~850 us into the frame, so the report went out at ~990 us and missed the poll.

core 1 writes every `KEYS` straight into a table now (`KEYS_IN`) and rings the doorbell, so `link_task` isn't in the key path at all: in at 477-509 us every frame, report at ~600 us.

the windows are in. the central hands out a slot per tile in `PLACE`, furthest first, and the slot count. SYNC and `KEYS` jump every queue (each link has a key queue and a bulk queue now) and bulk waits for the free part, upstream till the last window, downstream till it can't push a SYNC late.

and the relay SM. in the windows under mine the child's Rx goes straight out my parent's Tx through PIO2, bit for bit, and core 1 doesn't send those `KEYS` again. tile 3 at 3 hops lands at 465 us instead of 514, 0 bad on every link for a minute.

it's off by default for now (`t all relay on`), and the windows are 44 us cuz SYNC still comes down store and forward, each tile's frame starts ~20 us after its parent's. SYNC through a relay SM too would get them to ~22 us.

core 1's passes are late more often than they used to be (~4k a 10 s at the start of the night -> ~40k with everything in, worst ~800 of 600 cycles). rx goes into the DMA rings so it doesn't lose anything, it's a few us of jitter, but it wants trimming.

---

## 2026-12-08: 4 tiles, and the layouts come off the json

tiles 4 and 2 joined, 3 upright in a row is exactly the [80%](../media/layouts/80-percent.png) and 4 is the 100%, 2x2 on their side is the 180%'s corner.

`tools/gen-keymaps.py` turns the layout json into `src/layouts.rs` and the central picks one by shape, the smallest it fits with the tiles the same way round, a shape that's only part of one gets its top left.

backspace right of the space now, in all of them.

the leds boot into the hues gradient (one gradient, a pastel colour per key type).

dimming goes on the SK9822's 5-bit current first now and the colour bytes only make up the bit between steps, with a step of hysteresis so nothing flickers on a boundary. `l steps` lights a grid to check the steps are linear, and they are near enough.

a tile on its own keeps its profile's actuation, tiles together go to 0.75 mm.

---

## 2026-12-05: keys lit by type, and the buck sings

every key shows what it is.

trans flag colours: letters and ; ' , . / white, numbers blue, the other symbols and esc / tab / bksp / del / enter / space pink, mods orange, brighter the deeper it goes.

the central sends each tile its 30 usages after a walk (`VIEW`, kind 18, routed by tile id like `PIXELS`), with where the tile sits and which way it's turned as the keymap sees it.

a tile that hasn't been told yet keeps the old red / blue depth view.

a walk wipes the central's routes till each tile's `KEYS` comes back up, so a tile only gets its `VIEW` after that.

caps is gone (blegh), that key is Mod till there's macros.

the LED buck whined with all 30 keys lit at rest.

dimming with the colour bytes is the SK9822's ~4.7 kHz PWM, and the TPS54302 at that light load is in Eco-mode pulse skipping, so the load pulsing landed right in hearing range.

dimming with the 5-bit current field instead (3 at rest -> 10 at the bottom, colour bytes at full) and it's quiet.

a TPS54308 (forced CCM, same footprint) would fix it for real on the next spin.

shape beats the cable now.

the grid gets turned so it lies wider than tall like the maps (2 tiles 12x5, one 6x5), and of those 2 turns the cable nearest the top wins, then left.

so a pair plugged in by an N port is the 60% with the cable out the left, not a 5x12 column where the bottom tile types nothing.

the lights stay in step over the whole grid now.

whatever pattern the central shows goes to every tile when it changes or a tile joins, and every 5 s each tile gets told how far in it should be, cuz each one runs off its own crystal.

the gradient lays itself out off the tile's `VIEW`, so it runs on over the joints the way the keymap sees it, `l grad trans a 30` lines up across both.

the joint still shows a bit cuz light bleeds through the edges differently, more on the long edge.

an old central and a new tile disagree on kind 18's length, so going to this build needs `update.py --check-last` once.

next is sorting out 2 powered tiles getting joined, then whatever a beta needs (a remote, a license, its own USB PID, a udev rule file).

---

## 2026-12-03: 2 full tiles, it's a 60% now

up comes off the cable.

the side the central's USB cable is plugged into faces up, off the PD chips seeing an attach, so a plain host cable with no contract counts.

both ports plugged is N, same port the USB mux picks.

`gr up` still wins over it but it's RAM only, a replug goes back to the cable.

moving the cable walks the grid again.

the keymap is the actual [60%](../media/layouts/60-percent.png), 12x5, 2 tiles on their side.

the 10x6 before was 2 portrait tiles side by side, which was never a layout, so stacking them just put half the keys off the map.

one tile on its side gets the left half with Esc and ` over z and x bottom left for osu.

both tiles have all 30 keys and i'm typing on it rn. *Yippee.*

next is keymaps per shape on U4 instead of 2 tables, then windows and the relay SM.

---

## 2026-11-24: one keyboard out of 2 tiles

a first cut of the [1 ms frame](intertile-comms.md#the-1-ms-frame-the-details-draft-nothing-picked).

the root sends `FRAME_SYNC` (kind 16) down the tree every 250 core 1 passes (1 ms off its own tick, no SOF yet).

every tile answers with `KEYS` (kind 17, tile id + 30 down bits) up to its parent, store and forward.

no windows and no relay SM in it yet.

kinds went 16 -> 32 so the core 1 tables doubled.

the central merges everyone's keys into its one report on a 10x6 keymap off the 60% layout, a lone tile gets the left half.

a tile that goes quiet for 20 ms has its keys let go.

tile 3's keys came out of tile 5's USB first try (RGui and Enter, that's where its 2 switches sit).

the tile on USB walks by itself now so there's no `gr` before typing.

`embassy-usb` takes 4 handlers, and a 5th one panics before USB even starts, so both tiles needed BOOTSEL to come back.

the bus reset and the configured flag share one handler now.

core 1's worst pass went 558 -> 586 of 600 cycles with KEYS going, which is getting *tight*.

frames start on the host's SOF now.

core 1 reads `SOF_RD` every pass and starts a frame when it changes, 11226 frames in 11227 ms, and a central with no host makes its own every 1.1 ms.

that read put core 1's worst pass at 601 of 600 cycles, so there's no room left in there.

every tile samples on SYNC.

core 1 rings a SIO doorbell at core 0 when a frame starts, and the scan + step run in an interrupt executor (`SWI_IRQ_0`) so nothing in the normal executor can make them late.

KEYS goes up a fixed 400 $\mu$s after SYNC.

stepped 150-570 $\mu$s after SYNC (worst 995) with it all sharing the one executor -> 235-319 $\mu$s.

the scan only runs once a frame now, not ~4 times a ms, and the LEDs got their own task.

the central waits for everyone's KEYS from the same frame before it builds the report, so its own keys don't beat the rest by a frame anymore.

built 464-683 $\mu$s after SYNC, 800 $\mu$s is the cutoff and anything later rides the next frame.

### Decision

SOF, consistent latency over lower latency.

next is windows and the relay SM, and finding where the host actually polls in the ms so the cutoff isn't a guess.

---

## 2026-11-23: it's a keyboard now, and U4 holds the settings

the central walks the grid (late on the 20th).

no more flooding COORDs, it asks each tile who's next to it a ring at a time.

`LOOK` frames (kind 6) carry SEE / PLACE / SAW with a 2 bit per hop source route, and `HERE` is just the tile id now, core 1 learns its routes off it.

no epoch means the 1 in 256 reboot repeat is just gone.

the tree is its own step after, for now a fewest hops stand in.

2 tiles found first try.

still open: a fast reboot doesn't get placed again, the same check ignores flip, a lost SAW drops a tile, and a second central doesn't mark the old one stale.

IT TYPES.

nkro HID keyboard (16 B report) with a boot fallback that resets on a bus reset, z and x bottom right for osu.

the keyboard is interface 0 so the CDC port is `-if01` now, `flash.fish` and `update.py` cope (update.py picks the raw HID by its report descriptor).

rapid trigger and 10 ms debounce.

the debounce cuz x's magnet snapped back up and bounced into a second tap 2-10 ms after the release.

a press from the top has to cross the actuation line, from under it rapid trigger takes over, no hysteresis band at the line anymore (that chattered).

real mm.

the GH39F reads ~1.48 counts/G at 3.3 V, the magnet is an N52 4 x 1.7 mm (Br 1.43 T), and the on axis field fit the measured counts with a 3.84 mm gap at the bottom.

a power law `(z0 - d)^-n` with n 3.7, z0 8.6 mm turns counts back into depth, the exponential (k 0.623 /mm) is in there commented out as the one knob version.

near the top 0.1 mm is only ~10 counts, under the ~12 count noise, so rapid trigger never moves less than 17 counts.

near the bottom it's ~29.

keys tune themselves.

the bottom is the 3rd deepest press so one or two freak ones get thrown out, the top follows the key at rest (~1 s), and each key votes on which way its magnet moves.

till 3 deep presses agree a key fires at 1 mm either way, then 0.5 mm.

z was getting stuck held cuz its magnet settled ~25 counts *past* where it sat at boot, that's what the voting fixed.

the new switches (way lower tolerance): full press ~465 / 515 counts on z / x, noise 14, 63 presses with 0 ghosts and nothing stuck.

U4 talks.

the QMI's direct mode on CS1 (GPIO19) at 25 MHz, 64 B a transfer from RAM with interrupts off (~25 $\mu$s) cuz nothing can come out of U3 while direct mode is on, not even a const.

4 KB: erase ~45 ms, program ~29 ms, read ~15 ms, 0 bytes wrong on tiles 3 and 5.

a 4 KB read in one go held the key scan up 2.3 ms, it yields every 64 B now.

ekv on U4's first MB (4 KB pages, 256 of them, pinned to `=1.0.0` so the on disk format can't move under it).

power fail safe, wear levelling, CRC, so 'industrial quality'™ without keeping 2 copies.

a key survived a reflash and kept counting.

profiles, 4 of them, actuation / rapid trigger / debounce each.

`pr` lists them and `pr 2 a 0.4` changes one live, no replug.

every field is its own ekv key and a missing one is the default, so a blank U4 types exactly like before and new fields just get added.

no names, change counter or schema version yet, nothing reads them till sync and the config app.

### Decision

settings live on every tile, synced, cuz any tile can be the central.

keymaps are per shape and shared across profiles, a shape is just the arrangement, and a new shape starts from the closest known one.

profiles hold feel and lighting, switched by a key action or the config app.

no stored animations, everything i want can be derived (presses rippling outward, layer / key type colours).

calibration gets relearned every plug in, it moves with temperature and whatever's nearby.

what a key learned (full press, direction) only gets saved as a baseline.

the saved direction is worth 2 of the 3 votes so one deep press confirms it, and the 3 deepest start at 7/8 of the saved full so a few light taps after plugging in can only pull it down 1/8 a session (the first try saved 175 over 416).

written at most once a minute, `fl k` shows it.

next is profiles over raw HID, keymaps per shape and the sync once the board is back together, then the walk's 4 gaps and a 3rd tile.

---

## 2026-11-20: update.py on raw HID, and hwtest is gone

[`update.py`](updates.md#updatepy) talks raw HID now, no console, no `k off`, no pyserial.

ids come off `GRID`, the after-reboot check is an idle `QUERY`, the central goes into BOOTSEL with the `BOOTSEL` report.

175 KB in 3.75 s a tile (47 KB/s), 0 go backs.

hwtest -> vo-fw on both and back again with vo-fw as the central, every CRC right, so vo-fw doesn't need hwtest for updates anymore.

the tree gets planned by the central, like Slot in [naming](naming.md) always said.

find the whole grid first, then pick the tree.

walk vs flood and what "best" means aren't picked yet.

hwtest is retired, everything it had lives in vo-fw now.

its tasks got merged into vo-fw's instead of next to them: keys_task still scans and paints, and the test patterns / stream / walk are just what it paints instead of the key colours.

both tiles on it, every command answers, bad apple still streams (60 PIXELS a second into tile 4, 0 bad).

`flash.fish` only builds vo-fw now (`./flash.fish 4 --no-default-features`).

the LEDs are in the key path, which hwtest hid by painting from its own task.

with the rail on a scan pass goes 222 -> ~1720 $\mu$s cuz the 128 B SPI write takes 1527 $\mu$s at 800 kHz, so keys get read slower than the 1 ms USB poll.

`l hz 2000000` gets it to 839 $\mu$s.

~~the 1 ms frame has to say where the paint goes (its own task, a faster SPI, or once per frame)~~ both.

it paints once a ms at 8 MHz now, ~170-210 $\mu$s a frame and a scan pass with the LEDs on is ~250 $\mu$s again, noise the same (worst 14 either way).

15 MHz (the EC20's max) was clean on both tiles through the shifter too, 8 is half of that for margin.

the 1 ms frame still gets to say *where* in the ms it goes.

USB says Voided Oblivion now (manufacturer "Voided Oblivion", product "Voided Oblivion Tile", like Wooting does it), not Cloveian.

the tile number stays in the serial.

`r 5vp` has `auto` now (vo-fw's VBUS rule, the default) next to `on` (waits for `bs_src`) and `off`.

`stream.py` still sends `r 5vp off` at the end, which is forced off now, `auto` is what it means.

### Decision

startup on first plug-in aims for 1000 ms.

cargo features for what a store bought keyboard wouldn't have: `console` (the shell, `t`, grid, status, leds, pd, and canvas streaming riding on the console port till it gets its own) and `bench` (hop, stress, hello / ping, `up`, gates, walk, forced rails).

both on by default, `--no-default-features` for neither and the old status monitor comes back.

next is picking how discovery works and what the tree optimizes, then the [1 ms frame details](intertile-comms.md#the-1-ms-frame-the-details-draft-nothing-picked).

multi hop updates once a 3rd tile is on the chain.

---

## 2026-11-19: updates over the links, and the relay SM

the tree stays put now.

it only rescans when a neighbour actually comes or goes (`CHANGED` up to the central, 50 ms debounce). [updates](updates.md) needed that so the routes don't move under an image halfway through.

### [Update mode](updates.md#select)

core 0 drops the executor and runs a loop purely from RAM, erases U3 and programs it straight off the links, CRC-32 at the end.

dry run, 512 KB at 216 KB/s.

for real, 160 KB in 1.36 s.

~117 KB/s tile to tile.

`update.py` does every tile from the pc (furthest first) and the central just relays (`RELAY` over USB) and goes last through picotool, 165 KB in ~~2.3~~ 0.41 s a tile (~395 KB/s) with 2 windows in flight and the central's key scan off for the transfer.

the scan was hogging the executor and letting one USB packet in a pass.

every CRC gets checked with `v` after it reboots.

`--check-last` is there for a build that changes COORD / HERE.

stranded tile 4 once, with an off by one byte START.

`./update.py abort` got it out.

no cable.

`up` not seeing the others after the central rebooted was the scan epoch starting at 0 every boot.

the first scan was epoch 1 again and tile 4 still had epoch 1 from the last boot, so it dropped the COORD as a dupe.

random start now, 8/8 reboots find both (was 1/4).

vo-fw has no links at all. so it can't take an update and `update.py vo_fw.uf2` would strand every tile it reached.

hwtest is the only thing that goes on them (for now).

### Decision

vo-fw is the real firmware and it gets the link stack, hwtest stays the test bench.

the [relay SM](intertile-comms.md#relay-sm-measured) works.

`hop` on PIO2 with tile 4 echoing tile 2's bits back mid bit.

106 ns round trip sampling mid bit (so ~80 ns a hop).

3000/3000 stress frames came back clean.

the first try lost every single one to a `[14]` left on the stop bit.

mux settle 15 -> 4 $\mu$s.

scan 317 -> 164 $\mu$s.

15 was carried over from the C firmware (with no reason).

swept it with `settle` / `mux` in hwtest. at rest nothing moves down to 0 and a held key on mux 0 (reads down when pressed, ~0.9 V falling step into it) was fine at 2 and ~190 counts short at 1.

mixed magnet directions can make a ~1.8 V step.

hence 4.

magnets all one way is the plan (reads down).

`update.py` with keys on 80 -> 142 KB/s.

tried the key scan awaiting its settles.

dropped it.

USB gets in between (keys on, 80 -> 327 KB/s) but a scan pass goes ~400 -> ~550-800 $\mu$s idle and the 1 ms frame decides where the scan sits anyway.

hwtest `s` shows the pass period.

`v` doesn't freeze the tile anymore, cuz the image CRC yields every KB and gets kept after the first one.

worst gap 53 ms -> ~1 ms.

update mode times out now (10 s of nothing and it does what ABORT does).

a stalled dry run came back at 10.3 s.

the 1 in 256 epoch repeat after a central reboot is still there (undecided if it's worth a wire change).

vo-fw has links now.

`link_core::start` brings core 1 and the 8 uarts up (from the lib). vo-fw shows up in the grid and took an update over the link (hwtest's `up 4 self w` wrote itself into it, CRC ok).

a QUERY while not updating gets the image size and CRC back (state IDLE), on both firmwares.

raw HID is the pc channel (like VIA / Wooting do it).

vendor page 0xFF56, 64 B reports (command byte first): VERSION, GRID, RELAY, BOOTSEL and update acks come back as ACK reports.

same `host` task on vo-fw and hwtest and all of it works through `/dev/hidraw` (needs `70-voided-oblivion.rules`).

~3.5 s a tile for updates once `update.py` moves over (one 64 B report a ms).

fast enough.

### Next

`update.py` onto raw HID. then the link stack into vo-fw is done enough. pick the [1 ms frame details](intertile-comms.md#the-1-ms-frame-the-details-draft-nothing-picked) (where the ms comes from, SYNC, windows, who flips the relay SM's modes), then the relay SM as the real tx program. multi hop updates once a 3rd tile is on the chain.
## 2026-11-15: core 1, actually cycle planned

the [core 1 loop](intertile-comms.md#core-1-loop) is in the lib now (`link_core.rs`) and it does rx through DMA rings, a pass every 600 cycles off the DWT counter, the same 3 steps every pass, zero copy slots, and tree routing learned off `HERE`.

grid, remote and canvas moved to core 0 (on `send` / `recv`).

the dedupe tables and most of the core to core atomics are gone with them.

idle pass 625 -> ~230 cycles, worst ~550 under 2 way stress.

0 late.

rx went 60 -> 45 -> ~10 cycles a payload byte (the [budget](intertile-comms.md#budget) has the real numbers and how).

bad apple on all 4.

0 bad frames anywhere.

yesterday the bottom 2 lost most of theirs.

bit relay over byte for upstream, cuz the relay SM was a bit relay all along.

own CRC table in RAM (the `crc` crate is gone).

### Next

the relay SM on a 2 tile chain, measure the hop.
## 2026-11-14: hwtest, 4 tiles talking

`hwtest` is a second binary in the fw repo that pokes every bit of hardware from a console, written so it can turn into the real firmware later.

single tile **all checks out**: keys (noise worst 14 against a deadband of 16), PD (9 V contract on port 2), +5VP (waits on `BS+ SRC`, `force` to skip), edge gates with the neighbour check, all 30 LEDs.

also *very* important pride flag modes.

links work at 9.375 M.

two way stress, 41k frames.

0 bad, 0 lost.

ping RTT ~30 $\mu$s.

core 1 is a plain loop in RAM (no executor).

async on core 1 kept losing the PIO wakes, then flash XIP misses stalled it.

worst pass 48 -> 6 $\mu$s once `link_core` and the CRC table moved to RAM.

the real budget is the rx buffer, 9 bytes, ~9.6 $\mu$s.

a pass longer than that drops bytes.

tile ids come off the OTP chip id (mapped to the number written on each board).

USB serial is that number now.

so `/dev/serial/by-id` has one per tile.

discovery (`COORD` / `HERE`) places all 4 with their rotation, `walk` lights every key across the grid in reading order ヽ(＊＞∇＜)ﾉ, and `t 4 status` runs a command on another tile.

replies still stall core 1 ~45 $\mu$s (memcpy lives in flash), `up` is manual till everything goes through one USB port, and the relay SM from [intertile comms](intertile-comms.md#relaying) is the plan for the scheduled frames.

### Next

relay SM on a 2 tile chain, measure the hop.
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

skeletoned the firmware section out before writing any code.

the board already dictates most of this and it's cheaper to collect it now than to find it one brownout at a time.

pulled the pin assignment together into a [pin map](pin-map.md) and the same pins grouped by function into a [truth table](truth-table.md) (what each state actually means at the other end).

the hardware pages stay the source of truth.

these are a summary.

summaries drift.

the pin map needed reconstructing from three sources (none of them is currently right on its own).

[pin-budget](../design-choices/pin-budget.md#a-starting-assignment) and [checklist section 9](../schematic-checklist.md) both predate the second I$^2$C bus (the submodule control pins and the current-sense cut too).

section 9's "spare" list still names pins that are assigned.

the reviews filled in GPIO33/36/37 from the raw files.

the netlist is the only authority.

the corner->physical-corner mapping and the `PD EN` side order still need reading off it.

**three** things are contested and would produce silently wrong firmware: CC crossed vs straight (docs say crossed, two reviews say straight with netlist evidence), the SK9822 colour order (the datasheet contradicts itself in one revision) and whether the [C1 fix](../schematic-design/power.md#revisit-2026-08-20-the-first-handoff) landed before the boards were ordered.

that last one gates every PD milestone.

if it didn't land the board is 5 V-only (and there's nothing to test against).

drafted the [platform decision](platform.md).

QMK and ZMK both fail on gates, not on scores (fixed build-time split topology and no PD concept).

so the real field is Pico SDK + TinyUSB, Rust/embassy, or bare Zephyr.

the table says Pico SDK at 88 % (and the sensitivity check says nothing *inside* the table flips it).

What flips it is **gate 6, whether the co-writer works in C**, which is a gate, not a row, and isn't mine to answer.

found **one** thing that needs deciding before any code: the docs say the master "updates the HID descriptors" when a pointing submodule appears.

that isn't possible after enumeration (it means a re-enumerate mid-use every time someone plugs in a knob).

fix is to declare a composite device up front (and just not send reports for absent hardware).

### Also noted

1000 Hz is the *ceiling* here, not a target.

RP2350 USB is full-speed and FS HID's minimum interval is 1 ms.

### Next

settle gate 6, then confirm the C1 fix status against the ordered gerbers, then a single-tile bring-up firmware (no mesh, no PD) that can actually answer the bench list on the [truth table](truth-table.md).

Back to [firmware index](index.md)
