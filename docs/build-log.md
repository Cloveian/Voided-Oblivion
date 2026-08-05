# Build log

dated, newest on top. a few lines per session: what got wired or decided, what tripped me up, what's open, what's next.

this is the pick-back-up-after-being-busy page. read the top entry and you're back in it.

calc details live in the [schematic-design pages](schematic-design/index.md), what was left to wire in the [schematic checklist](schematic-checklist.md), and what was left to place and route in the layout checklist.

"done" in here keeps moving.

## 2026-07-29

okie, PCB day.

refreshed the footprint library. (just reorganized it)

turned the hall sensors and moved the 0402 caps. just moved stuf around.

## 2026-07-28

okie so two sessions. schematic first: `AM0` and `AM1` (both `CD74HC4067SM`), the caps and the 0Ω resistors.

then made the PCB file and pulled everything onto it.

just the parts dumped on the board for now, no outline or routing yet.


## 2026-07-27

keys sheet today (`keys.kicad_sch`), no PCB yet.

put the LEDs on, and their caps, and the level shifter (U8, a `74AHCT125` for now).

## 2026-07-17

okie so i worked through everything the reviews left.

the whole power and USB/PD front-end is now done (bar a cap-derating pass). power schematic done!!

full as-built writeup in [implementation](schematic-design/implementation.md#resolved-the-front-end-as-built).

all 4 cold-start snags fixed: LDO to BS+, ref R21 to VBUS (20k), CC direct with 2x FUSB302BMPX on separate buses and a TS3USB30E data mux and Q1's R35 to 1M.

cleanup done: hysteresis (R22 10k + R46 1M on U11A), trip retarget to ~5.73V (R30->44.2k), gate soft-start (C44/C45), Q3 base-emitter R47 100k and mux VCC to 3V3.

PD decision locked: B (2x FUSB302), running 2 I$^2$C buses so both can be the plain BMPX (cheaper, 1 BOM line), pins GPIO30/31 for I2C1 and the budget is now 40/48.

docs updated: [chips](chips.md) (dropped TLV1805/AO3415/TMUX1574, added LM2903/TLV431/AO4407A/AO3401/BC857/BZX84C10/TS3USB30E/2x FUSB302), [comms](design-choices/comms.md) and [pin-budget](design-choices/pin-budget.md).

the only one left is the cap voltage-derating pass on the VBUS and PD+ ceramics ($\geq$25-35V).


## 2026-07-16

okie so i drew the full switching circuit (LM2903 dual comparator + TLV431 + Q1/Q2/Q3), including the enable-from-trigger trick: U11A runs both switches and U11B (swapped inputs + 3V3 pull-up) drives the clean-buck EN off the *same* comparison so the buck enable doesn't depend on PD+ (the rail it's starting).

full write-up in [implementation](schematic-design/implementation.md#build-out-the-actual-switching-circuit).

then a second review pass (aimed at cold-start bring-up order this time) found three latches the first pass (mine) missed (─ω─)

the LDO on +5VA was a boot deadlock, so the LDO VIN moved to BS+.

the TLV431 ref on +3V3 was a cold-start latch (comparator boots wrong state, holds itself off) so bias R21 and the TLV431 from VBUS.

CC through the unpowered mux means Rd never reaches the connector passively, so the source never gives VBUS. confirmed receptacle.

root cause is that 1 FUSB302 gives 2 CC pins and 2 orientation-independent ports need 4.

so that reopens the [comms](design-choices/comms.md) CC-mux decision: fix is either (A) a 5V-only secondary port or (B) 2x FUSB302.

undecided rn.

also Q1 wasn't fully turning off (R35 100k->1M).

next up is U11A hysteresis and dropping the trip to ~5.75V, gate soft-start (inrush), Q3 base-emitter R, cap voltage derating.

lesson: every latch was a rail depending on something downstream of itself.

walk the bring-up order explicitly.


## 2026-07-12

okie so i went to acctualy implement the VBUS front-end and reality pushed back.

documented it as implement -> snags -> re-brainstorm -> re-select in [implementation](schematic-design/implementation.md#vbus-front-end-the-6v-handoff) (didn't touch the original plan in [power](schematic-design/power.md): kept it as the record).

the XC6220's output is factory-fixed (331=3.3V), no external divider and the caps got swapped on the board so they should be Cin 10$\mu$F and Cout 4.7$\mu$F.

the TPS54302 is a buck so it can't make 5V below ~9V in.

PD steps (5/9/12/15/20) mean the lowest usable input is 9V.

doesn't break bootstrap, cuz pre-PD BS+ is raw VBUS through the P-FET.

ref-design starting values recorded (L=10$\mu$H, R2=100k, R3=13.3k, C6=75pF, 2x22$\mu$F out).

comparator snag.

almost powered the TLV1805 from the node it switches (bootstrap loop).

fix is just to power the detector from VBUS upstream.

re-select leaning B: a wide-Vin voltage supervisor (TPS3760-class) plus discrete Q1/Q2, over keeping the discrete comparator (A) or a mux and eFuse (C, which reintroduces the 60V TPS1663 cost on the 20V PD+ path).

next up is the TPS3760 specs, Q2's device and gate drive, and maybe a B/C hybrid (power-mux just for BS+).

naming to reconcile: the KiCad session called the shared 5V `+5V_BUS` and the vault calls it `BS+`.

pick one so the nets match the docs.

## 2026-07-05

okie so i worked out the VBUS front-end wiring: 2x SS54 combine the ports into VIN and a TLV1805 comparator watches VIN and drives Q1 (VBUS->BS+, default on) and Q2 (VBUS->PD+, default off) at ~6V.

decided the 3V3 LDO taps BS+.

otherwise it's chicken-and-egg (buck needs PD+ needs MCU needs 3V3).

BS+ is live the instant any cable's 5V arrives.

decided backfeed protection is an SS54 Schottky per port on the VBUS->PD+ path (Schottky fine on HV rail).

fixed a BOM error.

the LDO was listed as `XC6220B332MR / 300mA / SOT-23-3`.

the real part is the XC6220B331MR, 1A, SOT-25 (5-pin, CE).

CE ties to VIN (always-on).

conventions locked: net names PD+/BS+/gated-5V/3V3/GND, 0402 default for R/C/jumpers (exceptions: inductors, HV-rail bulk caps, SMA diodes) and 0Ω jumpers on all digital enable and select pins (default populated).

next up is Q2's device type and gate drive (P-FET vs N-FET+charge pump), the comparator reference source and hysteresis values, and steno flash 2nd-chip against boot-only.
