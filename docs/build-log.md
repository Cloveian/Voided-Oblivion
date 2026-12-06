# Build log

calc details live in the [schematic-design pages](schematic-design/index.md)

"done" in here keeps moving >w<

the commits go `schematic done?` back in 2025, then `power schematic done`, then `i think the schematic is acctualy done this time, (besides little tiny things)`, then `pcb almooost done`, then `i think everything but silk is acctualy done this time for reals`.

so read any "done" below as done enough to move on.

## 2026-12-05: the one footprint mismatch

the one actual mistake in the design. C26 and C131 (the two 4.7$\mu$F input caps on VBUS) are on 0402 footprints, but the part i ordered for them is `C51205`, a 4.7$\mu$F 50V cap in **1206**. it doesn't fit.

so i put a 10V cap on there instead. 20V pd would put VBUS way past that, so the firmware never asks for more than **9V**. it's usb pd tho, so any pd charger still works, it just ends up at 9V.

the schematic and the ordered BOM both say 50V 1206 for these two, only the footprint is wrong.

next spin: C26 and C131 get a 1206 footprint, same as C28/C29/C34/C35. i went through the BOM lines that list a size and none of the others are off (didn't check the ICs or connectors).

## 2026-12-05: stale fixes

fixed a whole lot of stale stuff

## 2026-08-20

hours logged that day: 6:40

okie so i ran a blind agent review and it found the fifth cold-start latch.

the experiment was giving ai only the KiCad files, the datasheets and a one-page requirements brief (no docs, no prior reviews, no accepted-risk list) to break the anchoring chain, cuz all the inherited reviews inherited the last ones' triage and this page's numbers.

it worked better than i was hoping it would.

full working in [power](schematic-design/power.md#revisit-2026-08-20-the-first-handoff).

the big one: the first 5V->PD handoff kills BS+ and latches the clean buck off.

at the trip Q1 opens and BS+'s only other source is +5VA, which doesn't exist yet cuz U5's VIN is PD+ (born at that same instant, behind Q2's like 1-3ms soft-start) and then the TPS54302 runs a fixed 5ms internal soft-start.

so that's $\geq$6ms of no BS+ source against ~65$\mu$s of holdup.

the MCU and both PD PHYs brown out mid-negotiation.

and then R34 latches it. the buck's EN pull-up references +3V3 (which just died) and the EN pin's own ~1$\mu$A pull-up can't fight 100k into a discharged rail.

the board as drawn is a 5V-only keyboard.

this pcb is being homophobic bro (╥﹏╥)

four review passes missed it.

the blind agent review one found it on the first bring-up walk.

again? really?

'cold-start latches: the sequal': the sequal

why everyone missed it is that this repo's own docs said it was fine.

power.md's "handoff dip ~3.1$\mu$s, harmless" models a *steady-state* renegotiation (where +5VA is already up), never the first handoff, which is the only one that matters.

worse, the page's scope note literally says U5's soft-start "lands right in the window where U11A is deciding". i was looking straight at the collision and filed it as an oscillation question.

a wrong number in a trusted doc is worse than no number (everyone verifies against it instead of re-deriving).

third time "walk the bring-up order explicitly" has earned its place.

the fix is embarrassingly small.

move U5's VIN from PD+ to VBUS and make it always-on cuz VBUS never disappears during a negotiation (it just changes value) and the buck rides 4.5-28V and that means +5VA is already up when Q1 opens.

U9 catches BS+ in $\mu$s and the entire failure stops existing. gap, brownout, latch, all of it.

EN just floats now (R34 deleted, U11B's output disconnected). the enable-from-trigger trick is superseded (it confused the buck's input with its output).

C26 goes 10$\mu$F -> 2x 4.7$\mu$F (C51205) so the input caps landing on VBUS stay under the 10$\mu$F attach ceiling. 9.8$\mu$F total against 10.4 with a single 10$\mu$F.

decided here, and it got applied in KiCad afterwards (R34 gone, C26 is 4.7$\mu$F).

the wrong belief that probably caused the wiring was my 07-12 note *"TPS54302 can't make 5V below ~9V in"*.

it's just wrong.

the part does 100% duty and regulates 5.08V from ~5.13V in (at the clean rail's load). 9V was only ever a *PD-menu* fact (nothing offered between 5 and 9). the silicon has nothing to do with it.

if the buck is useless at 5V there's no reason to feed it VBUS. kill the belief and the better topology falls out. erratum'd in power.md.

also out of the blind agent review pass, verified real:

- both buck SW nodes route ~29mm through all four layers with 9 vias each (the highest-dV/dt nets on the board perforating the GND plane), so reroute as short top-layer links.
- the stackup table says 0.1mm prepreg while the DRC rules assume 0.2104mm. idk which is right, reconcile before impedance matters.
- Q1 carries the whole array's BS+ in 5V-only mode (like 2-3A worst through a SOT-23). new firmware note: cap 5V-only array draw for Q1's thermals too, on top of the source's Rp.
- the edge UART contacts are direct-to-GPIO with 5V/20V one contact away. series R is just cheap insurance.

doc corrections landed while i was in here.

comms.md SEL section, where port 1 wins now (flipped when the mux-select bug was fixed on 08-18, doc never followed). also marked the D3 3V3-zener fix done.

what the blind agent review got wrong is worth keeping too.

it first called the LM66100 CE->VOUT strap a critical bug (it's ofc the datasheet's own config), re-flagged half the accepted-risk list and mis-cited the buck's EN abs max (6.5V when it's 5.5V).

like 60% of its findings were noise but triage was fast cuz the false-positive lists already exist, and the 40% included a bug worth more than every sighted review combined.

would run again before any future respin.

### Next

~~ima apply the VIN move in KiCad (U5 VIN + C25/C26 to VBUS, delete R34, NC U11B's output, C26 -> 2x 4.7$\mu$F, place the second cap), reroute the two SW nodes, settle the stackup number, then gerbers -> gerber analysis -> order.~~ the VIN move is done and the board went to fab, see the [time log](time-log.md).

## 2026-08-17

hours logged that day: 1:40

finished the LED chain and stoped. yippee

just the per-LED tracks, the trunk was already in. ripped a bit back off SM+ while i was in there.

pure routing day.

also power thinking and stuf.

im too eepy for this rn.

## 2026-08-16

hours logged that day: 8:10

okie so this is the big one™. routed most of the board in two goes, +3V3 was the bulk of it. pcb almooost done (╯°□°)╯︵

started the LED chain proper, and deleted H1 and H10 while i was at it.

moved the GND and +3V3 zones around too.

## 2026-08-15

hours logged that day: 4:55

okie so put the board back, then did the rails.

ripped out like 80 tracks first. >:c

then filled in the main power rails and started the per-side PD stuff.

that's what rip-up and reroute looks like.

## 2026-08-14

hours logged that day: 2:25

edges and corners. the little signal lines for each, nothing big.

## 2026-08-13

hours logged that day: 4:00

did lots. bunch of power and the mux(s)

did most of the PD+ zones while i was at it.


## 2026-08-12

hours logged that day: 10:10

power input routing. blaaa why does placeing and routing things take so looonnggggggggg >:c

(USB-c ports too)

VBUS zones front and back.


## 2026-08-09

hours logged that day: 7:55

okie so i said the schematic was done, besides little tiny things.

drew the two edge-connector footprints (`PG-6P-2.5-5.5H-SM-RA`, male and female) with a pogo-pin step model. that was next up after picking the connector on 08-08.

and the 5-pin machined female pin headers sunk, the submodule connector i settled on 08-08. both connectors drawn now.

started `analysis/` and wrote the first review page, [schematic review 2026-08-08](review/schematic-review-2026-08-08.md), then the DRC rules file, [pcb-stackup](design-choices/pcb-stackup.md) and the [sourcing pass](sourcing-pass-2026-08-09.md).

then more edits on the root sheet, power and keys. drc rules and stuff lol

## 2026-08-08: the sequal

hours logged that day: 6:00 (shared with the other entry for this day)

okie so this started as "is the MAX40203 even available" and turned into three connected decitions.

full working in [power](schematic-design/power.md#ideal-diode-lm66100-u9), [submodules](design-choices/submodules.md#revision-5-pins-not-4-for-a-senseid-line) and [comms](design-choices/comms.md#revisit-the-piosm-allocation-was-built-on-a-wrong-assumption).

summary so far:

- the ideal diode went MAX40203 -> LM66100DCKT (C2832141). stock was the trigger, but its cheaper, lower R and in a package the fab can acctualy place.
- CE goes to VOUT. i first said GND, and the datasheet says VOUT. getting it wrong turns the part into a plain switch with no blocking, so everything looks fine while BS+ quietly feeds PD+. worst possible failure shape, silent. (;ﾟﾛﾟﾉ)
- added `BS+ SRC` off the LM66100's ST pin, pulled to +3V3. went in as telemetry and turned out to be the interlock for the submodule power question.
- BS+max at 5.95V against a 6.0V abs max is structurally unfixable, so i recorded it as accepted. only a >6V part closes it.
- the submodule connector went 4 -> 5 pins, `ID GND 5V Rx Tx`. the gap was never pin count, it was detection: the Rx-idle trick needs an MCU on the far end, so a dumb module reads as absent forever.
- corner power is B now. i'd scored "works without PD" as one criterion out of eight and got a confident winner that fails it. a requirement is a gate. gates come before the scoring, and i kept the wrong matrix in the doc with the lesson on it.
- swapped the group switch to AP2171WG-7 (C110466) cuz SY6288 isnt in any KiCad library and i couldent verify its pinout. 1A instead of 2A, so the published contract becomes $\leq$300mA a port and $\leq$1A total. logged the variant trap too: `SY6288A` is the same package and the same 2A with no protection at all, so the `C` suffix was the whole reason for that part.
- U16's EN is tied to GND through a 0Ω and AP2171W is active-high, so the submodule rail can never turn on as drawn. needs 4.7kΩ and a `SM EN` GPIO.
- moved all four inter-tile sides to PIO and two submodule corners to hardware UART. the PL011 only goes to 7.8 Mbaud where a PIO UART does like 18.75, so the slow ceiling was sitting on the inter-tile links, the ones carrying every tile downstream. still 12/12, so its a pure reallocation.
- F11 drops out of the design entirely and the 2+2 rotation pairing dissolves with it.
- C41 got repurposed to 1$\mu$F on `+5VA`, which fixes the attach inrush i wanted it deleted for on 08-05 and drops the cap footprint defect 5 -> 4.
- [pin-budget](design-choices/pin-budget.md) has understated by 2 since 07-17. GPIO 44/48, ADC 6/8, 4 spare rn.
- idk whether AP2171W's OCP latches or auto-retries, Diodes bot-blocks the datasheet. flagged for pre-fab.

## 2026-08-08

hours logged that day: 6:00 (shared with the other entry for this day)

okie so i picked the edge connector and it unblocked the per-side FET (two decitions that turned out to be the same decision).

full working in [module-connectors](design-choices/module-connectors.md#revisit-i-picked-a-real-connector-and-it-killed-the-custom-cutout-idea) and [power](schematic-design/power.md#hv-per-side-switches-picking-the-fet).

summary so far:

- bought a connector instead of designing one. PG-6P-2.5-5.5H-SM-RA (Shenzhen Yiwei), 2 per side, one male + one female. the pogo-in-a-routed-cutout physics was fine, the risk wasnt: an unproven footprint hand-soldered x40, and i'd misread the same pin drawing twice in one sitting (,,¬⤙¬,,). its single-source too, so buy spares.
- the gender rule goes by rotation cuz "male on the left half" is meaningless once the edge rotates: clockwise every edge is male-then-female, which is *why* it self-mates. pinout grew 8 -> 12 contacts, `GND GND HV HV BS Tx | Rx BS HV HV GND GND`, GND outboard.
- the unblock: 4 HV contacts x 1A = 4A hard ceiling per side, $\geq$2A continuous target. thats the number the [FET research](research/fet-switching-and-gate-drive.md) called *"the single biggest lever"*.
- the FET went AO3401A -> AO4407A x4, 392/460 against 222 for the status quo. redoing the thermals honestly rules SOT-23 out at the connector's own rating, and its +\$0.26/tile with no new BOM lines.
- side effect worth as much: $\pm$25V Vgs kills AO3401A's $\pm$12V problem on a 20V rail, the research's *"single sharpest edge in this whole design"*. the 4 gate clamps went mandatory -> margin -> cut.
- no inset sequencing, all 12 contacts break together, so hot-unplug safety rests on PD voltage. default 9V, cuz 12V isnt a required PD step.
- found while wiring it up that a MOSFET is a *unidirectional* switch: an open switch blocks outbound only, so a neighbour that enables its switch feeds current into me. the partition scheme still holds, but cooperatively. [design-choices/power](design-choices/power.md#per-side-control) said "boundary switches stay open" as though that isolated both ways, corrected there and worked through in [power](schematic-design/power.md#the-body-diode-an-open-switch-only-blocks-outbound).
- source goes on PD+ and drain on the connector so every body diode points inward, and firmware has to turn an edge switch off on neighbour loss. the Rx pull-down detection is load-bearing now.
- RP2350-E9 is worse than "weak pull-down", so fit 4.7kΩ, 10k just fails outright. affects A2, fixed in A3. the repo's RP2350 PDF was a truncated download. [working](schematic-design/mcu.md)
- i was wrong about GPIO6/7. i extrapolated the RP2040 `+2 = CTS` pattern, but RP2350 adds an F11 column so it *is* a valid UART1 pair. real gotcha, but firmware's. [working](schematic-design/comms.md#which-function-number-superseded-inter-tile-is-all-pio-now)
- killed the current sensing entirely, 383/450 for none at all. the fast fault is bounded by the PD source's own limit and the slow one is firmware-preventable for free. ADC 6/8 -> 2/8 and GPIO42-45 freed.
- the research was wrong: the sequal. the gate-drive values are backwards, so drawn as specified the switch never turns on. corrected, tho turn-off comes out like 20x slower than turn-on.
- also pinned the level-shift NPN and fixed the BZX84C10 quantity in [chips](chips.md).
- submodule connector closed: 4-pin machined (Swiss) pin headers, socket on the tile. riskable warned they wear out, a real objection on the wrong axis cuz submodules mount and stay. [working](design-choices/submodules.md#picking-the-connector-body-machined-pin-headers)

## 2026-08-05: the sequal

hours logged that day: 7:25 (shared with the other entry for this day)

okie so i ran 11 independent agents, one per chip block, each one got the project's power architecture and the role its part has to play but deliberately not the schematic so their conclusions could be diffed against what i acctualy drew.

results in [research](research/README.md) (10 pages). no RP2350B page on purpose, i'm doing that one myself.

then filled in [power](schematic-design/power.md), [comms](schematic-design/comms.md), [keys](schematic-design/keys.md), [rgb](schematic-design/rgb.md) and [mcu](schematic-design/mcu.md) with as-built values plus the derivations.

the big one is the [capacitor footprints](schematic-design/implementation.md#capacitor-footprints).

5 caps have values that don't exist in the 0402 footprint they're drawn in (4x 22$\mu$F, 1x 100$\mu$F) and C26/C31 are 10$\mu$F 0402 sitting on the 20V PD+ rail where only 6.3V parts exist.

so the "cap derating pass" that's been open since 07-17 was the wrong framing.

these parts can't be *ordered*, never mind derated. (╥﹏╥)

C41, the 100$\mu$F on BS+, should just be deleted.

Q1 is default-on, so BS+ bulk is presented to the connector at attach: 110$\mu$F against USB's 10$\mu$F ceiling, like 550mA of inrush against a 500mA default source.

deleting it just fixes the inrush and an unbuildable part at once.

C24's 10$\mu$F is all the LDO asks for.

the LDO is the thermal bottleneck and that makes hall bank-gating mandatory.

the XC6220 dropping 5->3.3V at 400mA is TJ ~138$^\circ$ C at 25$^\circ$ C ambient, past its own 125$^\circ$ C design point.

safe ceiling is like 250mA.

and the GH39F's power-on settling time isn't specified anywhere (so idk what it is), which is exactly the number gating depends on, so that's a bench measurement before fab.

where the research was wrong and the board was right: the comparator agent derived a 7.36V trip (more margin from vSafe5V than my 5.73V).

but it only saw the LM2903 so it couldent know BS+ gets dragged to the trip by Q1 and that BS+ feeds an LDO with a 6.5V absolute max.

7.36V would kill it.

good reminder that a per-chip read can't see a constraint living two parts away.

where the board is tight.

the falling trip is 5.68V against vSafe5V's 5.5V ceiling, so 180mV against a $\pm$157mV RSS error budget.

fix is just a TLV431B ($\pm$0.5%) and 0.5% divider resistors, about a cent.

smaller stuf found:

- AM0:15 and AM1:15 are floating (tie to GND)
- the USB SEL zener clamps at 5.1V but the mux VCC is 3.3V and its latch-up spec explicitly excludes the S pin (use a 3.3V zener)
- FUSB302 INT pull-ups are 100k vs 4.7k typ
- no OVP on the FUSB302 VBUS sense pin
- external ESD (TPD2E2U06) still isn't placed and the mux has no IEC 61000-4-2 rating at all

confirmed good:

- per-port VBUS sensing is wired correctly
- Rd comes from the FUSB302's dead-battery clamp so no external 5.1k is needed (and checklist section 6 is stale for saying otherwise)
- D$\pm$ shorted at the receptacle per spec
- mux VCC correctly on 3V3
- scan budget like 116$\mu$s against 1ms, even on the pessimistic slew-limited maths

SK9822 brightness has to be clamped to $\leq$10 of 32 in firmware.

the datasheet calls 11-32 "not recommended" on package thermal grounds and it's like 500mA for the chain at level 10 against ~1.9A unrestricted.

that's separate from the PD power budget tho.

3 datasheets in the folder are mislabeled (SS54-schottky.pdf is actually a 1N5817 and two "app notes" are unrelated ADJ issues) and the agents fetched correct replacements plus 11 new datasheets.

## 2026-08-05

hours logged that day: 7:25 (shared with the other entry for this day)

okie so i went to write up the level shifter as a "better safe than sorry" precaution and it turned out not to be one.

full working in [rgb](schematic-design/rgb.md#picking-the-level-shifter), snag writeup in [implementation](schematic-design/implementation.md#rgb-level-shifter).

it's mandatory.

the SK9822-EC20's VIH min is 3.4V and the 3V3 rail's best case is 3.366V, so direct drive is out of spec at *every* condition, not "marginal".

my original "add 74AHCT if marginal" note was the wrong framing.

the 74LVC1G125 is a trap.

its VIH is 0.7xVCC, so 3.5V at 5V and it fails identically to direct drive.

AHCT and HCT are the flat-2.0V-VIH families, LVC isn't.

i would absolutely have grabbed it for being the cheapest and best-stocked buffer on LCSC (｡◔‸◔｡).

the real find: the shifter is on gated-5V but the MCU is on always-on 3V3 so with the big buck off the MCU back-feeds a dead rail through the buffer's clamp diodes.

same shape as all four cold-start latches.

i just never ran that pass on the RGB sheet.

the lesson didn't transfer between sheets.

cold-start latches: the sequal.

new part is the SN74LVC2T45 (C15741, VSSOP-8, 17k stock, \$0.16): dual-supply with VCCA on 3V3 and VCCB on +5VP, DIR high and Ioff partial-power-down.

scored 323/370 against 186 for the 74AHCT125 on the board.

fallback is 2x SN74LVC1T45 (C7843).

docs updated: [rgb calcs](schematic-design/rgb.md) (math + full re-select), [chips](chips.md) (level shifter had no BOM line at all), [checklist](schematic-checklist.md) section 5 and [index](schematic-design/index.md).

board is behind the docs rn.

U8 74AHCT125 is still placed on +5VP and the swap is the next edit.


## 2026-07-29

hours logged that day: 0:05

okie, PCB day.

refreshed the footprint library. (just reorganized it)

turned the hall sensors and moved the 0402 caps. just moved stuf around.

## 2026-07-28

okie so two sessions. schematic first: `AM0` and `AM1` (both `CD74HC4067SM`), the caps and the 0Ω resistors.

then made the PCB file and pulled everything onto it.

just the parts dumped on the board for now, no outline or routing yet.


## 2026-07-27

hours logged that day: 0:10

keys sheet today (`keys.kicad_sch`), no PCB yet.

put the LEDs on, and their caps, and the level shifter (U8, a `74AHCT125` for now).

## 2026-07-17

hours logged that day: 1:45

okie so i worked through everything the reviews left.

the whole power and USB/PD front-end is now done (bar a cap-derating pass). power schematic done!!

full as-built writeup in [implementation](schematic-design/implementation.md#resolved-the-front-end-as-built).

all 4 cold-start snags fixed: LDO to BS+, ref R21 to VBUS (20k), CC direct with 2x FUSB302BMPX on separate buses and a TS3USB30E data mux and Q1's R35 to 1M.

cleanup done: hysteresis (R22 10k + R46 1M on U11A), trip retarget to ~5.73V (R30->44.2k), gate soft-start (C44/C45), Q3 base-emitter R47 100k and mux VCC to 3V3.

PD decision locked: B (2x FUSB302), running 2 I$^2$C buses so both can be the plain BMPX (cheaper, 1 BOM line), pins GPIO30/31 for I2C1 and the budget is now 40/48.

docs updated: [chips](chips.md) (dropped TLV1805/AO3415/TMUX1574, added LM2903/TLV431/AO4407A/AO3401/BC857/BZX84C10/TS3USB30E/2x FUSB302), [comms](design-choices/comms.md) and [pin-budget](design-choices/pin-budget.md).

the only one left is the cap voltage-derating pass on the VBUS and PD+ ceramics ($\geq$25-35V).


## 2026-07-16

hours logged that day: 0:45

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

hours logged that day: 0:15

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

hours logged that day: 0:25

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
