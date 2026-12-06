# Power: schematic-design calcs

Datasheet math and part picks for the power block.

- Parts: [chips](../chips.md)
- Wiring and behavior: [power design-choice](../design-choices/power.md)
- The story of drawing the front end (implement, snags, re-select): [implementation](implementation.md)

Rails: PD+ (HV, 5.7-20V), BS+ (bootstrap 5V, always on), +5VA (clean buck out), +5VP (gated buck out, RGB/submodules), +3V3 (clean), GND.

Values here are what's in the schematic, with the math behind them.

## Contents
- [Clean buck: TPS54302 (U5)](#clean-buck-tps54302-u5)
- [Big buck: TPS54302 (U6)](#big-buck-tps54302-u6)
- [Picking the inductors (L2/L3)](#picking-the-inductors-l2l3)
- [3V3 LDO: TLV76733DRVR (U7)](#3v3-ldo-tlv76733drvr-u7)
- [Ideal diode: LM66100 (U9)](#ideal-diode-lm66100-u9)
 - [Accepted risk: 5.95V on a 6.0V part](#accepted-risk-595v-on-a-60v-part)
- [Reference: TLV431 (U10)](#reference-tlv431-u10)
- [Threshold detector: LM2903 (U11)](#threshold-detector-lm2903-u11)
- [Q1: VBUS→BS+ switch (AO3401)](#q1-vbusbs-switch-ao3401)
- [Q2/Q3/D4: VBUS→PD+ switch (AO4407A + BC857 + BZX84C10)](#q2q3d4-vbuspd-switch-ao4407a--bc857--bzx84c10)
- [HV per-side switches: picking the FET](#hv-per-side-switches-picking-the-fet)
 - [The body diode: an open switch only blocks *outbound*](#the-body-diode-an-open-switch-only-blocks-outbound)
- [Backfeed diodes: LM74700-Q1 (D1/D2)](#backfeed-diodes-lm74700-q1-d1d2)
 - [Re-select: SS54 → LM74700-Q1](#re-select-ss54--lm74700-q1)
- [Bulk caps and the footprint defect](#bulk-caps-and-the-footprint-defect)

## Clean buck: TPS54302 (U5)

5.0V from VBUS (was PD+, moved in the [first-handoff revisit](#revisit-2026-08-20-the-first-handoff)), always on, ~150-300mA. Feeds the 3V3 LDO (through BS+) and gets OR'd onto BS+ by the ideal diode.

### Datasheet refs
- TI SLVSDG6C. Vref 0.596V (+/-2.5%, 0.581-0.611), section 5.5.
- fSW 400kHz typ (290-510). VIN UVLO 4.1V typ rising. EN 1.23V rising / 1.16V falling.
- Fixed 5ms soft-start, no SS pin, no PG pin.
- R$\theta$JA 118.9$^\circ$ C/W bare, 57.2$^\circ$ C/W on TI's EVM. No exposed pad, so copper is the only heat path.

### Math: feedback divider
The top leg $R_{\text{top}}$ is R18 49.9Ω + R19 100kΩ in series, the bottom $R_{\text{bot}}$ is R20 13.3kΩ:

$$
R_{\text{top}} = 49.9\,\Omega + 100\,\text{k}\Omega = 100.05\,\text{k}\Omega
$$

$$
V_{\text{out}} = V_{\text{ref}} \cdot \left(1 + \frac{R_{\text{top}}}{R_{\text{bot}}}\right)
= 0.596\,\text{V} \cdot \left(1 + \frac{100050}{13300}\right)
= 0.596\,\text{V} \cdot 8.5226 = 5.080\,\text{V}
$$

That is +1.6% against 5.00V nominal.

Vref tolerance alone spreads it to 4.952-5.207V before resistor tolerance. That's fine, the rail feeds an LDO with 1.7V of dropout headroom and LEDs that don't care.

R18 just isolates the FB tap from the output node, so the divider is effectively R19/R20.

### Math: inductor (L2 = 10uH)
Ripple $\Delta I$ at $V_{\text{in}} = 20\,\text{V}$, with $L = 10\,\mu\text{H}$ and $f_{\text{sw}} = 400\,\text{kHz}$:

$$
\Delta I = \frac{V_{\text{out}}(V_{\text{in}} - V_{\text{out}})}{V_{\text{in}} \cdot L \cdot f_{\text{sw}}}
= \frac{5(20-5)}{20 \cdot 10\mu \cdot 400\text{k}} = 0.938\,\text{A p-p}
$$

Below half that ripple the converter is in DCM:

$$
I_{\text{load}} < \frac{\Delta I}{2} = 0.469\,\text{A}
$$

Load is 150-300mA, so this buck is in DCM / pulse-skip the whole time. Peak inductor current stays under ~0.77A. DCM behind 44uF and an LDO is fine, so 10uH stays.

### Result / parts (as-built)
| Ref | Value | Role |
| --- | --- | --- |
| R19 / R20 | 100kΩ / 13.3kΩ | FB divider -> 5.08V |
| R18 | 49.9Ω | FB sense isolation |
| C30 | 75pF | feedforward across R19 (TI ref-design value) |
| L2 | 10uH | DCM at this load |
| C28, C29 | 22uF * 2 = 44uF | Cout, matches TI Table 7-2 |
| C26 / C25 | 10uF / 0.1uF | Cin bulk / HF |
| C27 | 0.1uF | CBOOT |
| R34 | 100kΩ | pull-up to +3V3 for the U11B open-collector EN (goes away in the revisit below) |

### Notes
- ~~EN comes from U11B as built. `+5VA EN` is U11B's open-collector output, pulled to +3V3 by R34, so EN sees 3.3V.~~ Gone. EN floats now (internal pull-up, always on), R34 is deleted and U11B's output is NC. See the revisit below.

### Revisit (2026-08-20): the first handoff

An agent review of my schematic found the fifth cold-start latch: the first handoff.

At the trip Q1 opens, and from then on BS+ only has +5VA. At the *first* handoff +5VA doesn't exist yet.

U5's VIN is PD+, which only comes alive through Q2's ~1-3ms gate soft-start. Then the TPS54302 runs its own fixed 5ms soft-start (section 6.3.9, no pin, can't be changed).

The gap until +5VA exists is $\geq$6ms. Against that:

| Rail | Holdup | From |
| --- | --- | --- |
| BS+ | ~15us | C24+C76 = 2uF at ~0.3A, down to LDO dropout |
| +3V3 | ~50us | ~25uF |
| total | ~65us | |

So the MCU and both PD PHYs brown out mid-negotiation, at any source slew rate.

Then it latches. R34 pulls `+5VA EN` up to +3V3, and +3V3 is the rail that just died.

The EN pin's own pull-up is only 0.7-1.55uA. Against 100k into a discharged rail that parks EN at ~0.15V, under the 1.23V threshold, so the buck can't start even with PD+ sitting at 9-20V.

Recovery is the source hard-resetting back to vSafe5V. Q1 recloses, and it loops.

As built, the keyboard only works at 5V, since PD+, +5VP, RGB and edge HV export are all unreachable.

The 3.1us dip in the [ideal diode notes](#ideal-diode-lm66100-u9) assumes +5VA is already at 5.08V. That holds for a steady-state renegotiation dipping back through the trip. The first handoff is the case it misses.

The fix: U5's VIN moves from PD+ to VBUS, and the buck is always on.

- VBUS never disappears during a negotiation (it just changes value, and the TPS54302 takes 4.5-28V). With the buck already running when Q1 opens, U9 catches BS+ within us, so there's no gap, brownout, reboot or latch, and the 3.1us dip math holds as written.
- EN floats (internal pull-up, which is the datasheet's own always-on config). R34 is deleted and U11B's output is left NC (inputs stay biased).
 - The [enable-from-trigger trick](implementation.md#the-enable-from-trigger-thing-the-good-bit) is gone. Its reason ("don't enable off the rail being started") doesn't apply, since the clean buck doesn't make PD+ and an EN referenced to its own VIN was never circular.
- Cin: C26 10uF -> 2x 4.7uF (`CL31B475KBHNNNE`, C51205, same CL31B 50V X7R family as the new 10uFs).
 - The input caps move to VBUS with the pin, and VBUS has the 10uF attach ceiling: 2x4.7 + C25's 0.1 + the ~0.3 already there = 9.8uF. A single 10uF would land at 10.4.
 - At 20V bias the pair is ~6-7uF effective, a bit under TI's ">10uF".
 - That's fine. Input ripple current is smallest exactly where the derating is worst: at 5V in the duty is ~100% and input current is almost DC, at 20V the duty is short.
- Pre-PD the buck idles in dropout at ~VIN behind U9 while Q1 carries the load. The OR handles this with sub-mA of overhead against the 500mA budget.
- Costs: possible faint Eco-mode coil whine in the seconds before negotiation (molded inductor, probably not audible), and the input hot loop now lives on a port-facing net, so route it tight when the corner gets redone.

Rejected:
- Re-referencing R34 to a VBUS divider kills the latch but keeps the reboot. The FUSB302s are on 3V3 too, so they lose their AUTO_CRC config mid-brownout and finishing the contract becomes a race against the source's PS_RDY timing. A PHY keep-alive island (schottky + ~47uF) could patch it, but the brownout would still happen.
- A separate bridging regulator for BS+ would work, but the moved buck already does that job.

> **Footprint mismatch on the ordered board:** C26 and C131 are on 0402 footprints but the 50V 1206 part above (`C51205`) doesn't fit them. i populated a 10V cap, so the firmware never requests more than 9V. see the [build log](../build-log.md#2026-12-05-the-one-footprint-mismatch).

Status: **applied in KiCad.** U5 VIN + C25/C26 re-netted to VBUS, R34 deleted, U11B output NC'd, C26 revalued to 4.7uF, one new 4.7uF placed (checked against the schematic, no R34 left).

The TPS54302 can make 5V from well below 9V in. It does 100% duty in dropout (section 6.3.10) and holds 5.08V from ~5.13V in at 0.3A (dropout = I * (85mΩ HS FET + 68mΩ DCR)), ~5.3V at 1.3A, ~5.5V at 2.6A. The 9V figure only holds as a PD-menu fact (nothing is offered between 5V and 9V).

## Big buck: TPS54302 (U6)

5.0V gated, for RGB + submodule ports, ~2A worst case.

### Math
Same divider (R25 100kΩ / R26 13.3kΩ, R24 49.9Ω) -> 5.080V, and the same 10uH. Ripple at $V_{\text{in}} = 20\,\text{V}$ is $\Delta I = 0.938\,\text{A}$ p-p.

Load is 2A, far over half the ripple, so this one runs in CCM across the whole range:

$$
I_{\text{load}} = 2\,\text{A} \gg \frac{\Delta I}{2} = 0.469\,\text{A}
$$

Peak is $2 + 0.469 = 2.47\,\text{A}$, and:

$$
I_{L(\text{rms})} = \sqrt{2^2 + \frac{0.938^2}{12}} = 2.02\,\text{A}
$$

The inductor needs Isat $\geq$3A and Irms $\geq$2.5A. 10uH is fine here.

Conduction loss at VIN=9V, D=0.556, off the 25$^\circ$ C RDS(on) figures, the only tabulated case:

$$
P_{\text{HS}} = 2.02^2 \cdot 0.085 \cdot 0.556 = 0.193\,\text{W}
$$

$$
P_{\text{LS}} = 2.02^2 \cdot 0.040 \cdot 0.444 = 0.072\,\text{W}
$$

So a conduction floor of ~0.27W. Switching loss isn't published, so i doubled it as a rough allowance:

| | |
| --- | --- |
| switching allowance | ~0.5W |
| R$\theta$JA | 118.9$^\circ$ C/W |
| $\Delta$TJ | ~60$^\circ$ C |

Fine at 25$^\circ$ C ambient, tight in a closed tile at 45$^\circ$ C+.

### Notes / gotchas
- EN is GPIO14 push-pull with R38 100kΩ pulling down, so it defaults off. A GPIO overrides the 0.7uA internal pull-up, so push-pull is fine as drawn.
- **!firmware-note!** The big buck has no input UVLO at all. If firmware asserts GPIO14 while PD+ is still ~5.7V, the buck runs in dropout into the LED chain.
- Don't enable +5VP until PD reports $\geq$9V.
- Overcurrent is hiccup. tHIC_WAIT = 512 cycles (1.28ms at 400kHz), then it shuts down and retries after 16384 cycles (41ms).
- The inductor is specced at Isat $\geq$3A against the 2.47A *operating* peak, so a hard output short saturates it before the IC's limit trips.
- The part picked doesn't change that: APH0624, 3.32A worst case, see [picking the inductors](#picking-the-inductors-l2l3).

## Picking the inductors (L2/L3)

L2 and L3 have been 10uH with no footprint and no part number since I drew them, which blocks a fab order.

### Identify
Both are 10uH, already settled in the [big buck](#big-buck-tps54302-u6) section, so this is just a part pick.

| | L2 (clean buck U5) | L3 (big buck U6) |
| --- | --- | --- |
| Load | 150-300mA | up to 2A |
| Mode | DCM across the whole range | CCM |
| Peak current | ~0.77A | 2.47A |
| Irms | ~0.3A | 2.02A |
| Minimum spec | Isat $\geq$1A | Isat $\geq$3A, Irms $\geq$2.5A |

The spec i care about most is DCR, specifically DCR x 2.02$^2$ at worst case.

The TPS54302 has no exposed pad (R$\theta$JA 118.9$^\circ$ C/W, the copper pour is the whole heat path) and the inductor sits on that same pour. So its I$^2$R is a second heat source next to a part already at $\Delta$TJ ~60$^\circ$ C at full load.

2A is a worst case though. The RGB chain at the recommended brightness ceiling is ~500mA and the rest is submodule ports.

At 500mA a 30mΩ part vs a 105mΩ part is 19mW. DCR only matters in the corner case: a full tile in a closed case at 45$^\circ$ C.

Gates:
- 10uH +/-20%
- Isat $\geq$3A, Irms $\geq$2.5A (L3)
- in stock at LCSC in real quantity (this goes to JLC assembled, so orderable means orderable there)
- shielded (it sits next to 30 analog hall sensors feeding a 12-bit ADC)

Most candidates fail on size: low-DCR parts are mostly 13x12mm, meant for 10A rails.

### Brainstorm
Isat/Irms below are from the manufacturer datasheets. LCSC's description field lists two unlabeled current numbers in inconsistent order.

| | part | LCSC | land | H | DCR max | Irms | Isat | stock | \$ @vol |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A | APH0630T100M (APV) | C5349698 | 7.0x6.6 | 2.8 | 68mΩ | 3.91A | 4.57A | 59.2k | \$0.052 |
| B | PSPMAA0603-100M-ANF | C436542 | 7.1x6.6 | 3.0 | 105mΩ | 3.0A * | 7.0A * | 38.8k | \$0.071 |
| C | PSPMAA0805-100M-ANP | C2962885 | 8.5x8.0 | 5.0 | 35mΩ | 6.0A * | 10.0A * | 7.6k | \$0.199 |
| D | APH1040T100M (APV) | C5349715 | 11x10 | 3.8 | 30mΩ | 7.8A | 8.5A | 9.5k | \$0.135 |
| E | XGL6060-103MEC (Coilcraft) | C3911721 | 6.7x6.5 | 6.1 | 20.4mΩ | 7.3A | 10.0A | 716 | \$2.88 |

\* typical only. APV publishes worst case *and* typical for both currents, PROD Tech only typical.

So B and C are flattered by about the same margin APV's own spread shows (~20%). B's 7.0A Isat is a typical number, A's 4.57A is worst case.

- Below 8.5x8mm there's basically no low-DCR part. The whole 7x6.6 class sits at 60-105mΩ. The one exception is the Coilcraft (20.4mΩ in 6.7x6.5), which costs 30x more and there are 716 of them.
- Height matters. The PROD Tech series has one land pattern in six heights (6.6x7.1mm at 1.8/2.0/2.4/3.0/4.0/5.0mm).

### Select
A: APH0630T100M (C5349698).

Against B, the best-stocked cheap one:

| | A | B |
| --- | --- | --- |
| DCR | 68mΩ | 105mΩ |
| Irms | 3.91A | 3.0A |
| LCSC stock | 59k | 39k |
| \$ @vol | \$0.052 | \$0.071 |

A also has a stock KiCad footprint.

I figured I'd pay a bit more for a low-DCR part, the 8.5x8x5.0mm 35mΩ one (C). It loses on height: 5mm of z on a low-profile board to save 0.14W in a condition that rarely happens.

#### The downside of A
Isat is 4.57A worst case (5.5A typ), under the TPS54302's 6A current limit. On a hard output short the inductor saturates before the IC's protection trips.

B's 7.0A wouldn't, but that's a typical figure.

Against the 2.47A operating peak A has 1.85x of margin, and the big buck notes assumed a 3A part, so this is already better than what was documented.

A short is survivable anyway. The IC hiccups (1.3ms on, 41ms off), and inductance dropping 30% past saturation only makes the current ramp faster inside that 1.3ms window.

What goes into the schematic is the land pattern. APV's datasheet shows APH0615 / 0618 / 0620 / 0624 / 0630 / 0640 / 0650 all on the *same* 2.35x 3.50mm pads, seven heights from 1.3 to 4.8mm on one footprint.

LCSC stocks three at 10uH:

| part | LCSC | H | DCR max | Irms | Isat | stock |
| --- | --- | --- | --- | --- | --- | --- |
| APH0624T100M | C19634013 | 2.2mm | 101mΩ | 2.51A | 3.32A | 1.5k |
| APH0630T100M | C5349698 | 2.8mm | 68mΩ | 3.91A | 4.57A | 59.2k |
| APH0650T100M | C5349687 | 4.8mm | 60mΩ | ~4.5A | ~5.3A | 0.8k |

So if the saturation trade ever looks wrong, or a batch goes out of stock, it's a stuffing change. That needs 4.8mm of z-clearance over the footprint, which has to be decided now.

### the L2 question: one part or two?
L2 only needs Isat $\geq$1A against a 0.77A peak, so it reuses the L3 part.

The big inductor is cheaper per unit than the 4x4x3.0mm alternative (SWPA4030S, C38117, \$0.063), has lower DCR (68 vs 130mΩ) and is the same height.

Sharing it means one BOM line and one JLC setup fee. The cost is 31mm$^2$ of board area, about 0.3% of a tile.

If placement gets tight, L2 can drop to the SWPA4030S (`L_Sunlord_SWPA4030S`). That's a different footprint, so decide before routing.

### Revisit: height

Height was a nice-to-have because [form factor](../design-choices/form-factor.md) calls low profile that. On a keyboard z is the dimension the case has to swallow, so 2.8mm vs 1.8mm matters.

Height now outranks board area, because width isn't a real problem.

I had assumed nothing over ~5.07mm fits outside a switch body. But U1 is a 10x10 QFN that overlaps switch bodies by 39.1mm$^2$, 32% of its own courtyard, and everything on this board sits partly under a switch.

Re-weighting doesn't flip the pick, since A was already joint-best on height among the parts that pass the gates. The runner-up changes from B to D (the 11x10mm low-DCR part), which is hurt less by the height penalty than C.

#### so the decision stays inside the APH family

Same footprint, seven heights. Running the existing gates (Isat $\geq$3A, Irms $\geq$2.5A) over the family:

| part | H | DCR | Isat | Irms | |
| --- | --- | --- | --- | --- | --- |
| APH0615 | | | 2.70A | 1.80A | fails both |
| APH0618 | | | | 2.00A | fails Irms |
| APH0620 | 1.8mm | | | 2.31A | fails Irms |
| APH0624 | 2.2mm | 101mΩ | 3.32A | 2.51A | passes |

APH0624 is the only part flatter than as-built that passes. That's 0.6mm off with one stuffing change and no layout change.

The Irms gate isn't relaxed to get APH0620 at 1.8mm. The true RMS load is ~1.7A, so 2.31A would be 1.36x and probably fine.

But the gate came out of the research derivation, and an [earlier pick that scored a requirement without gating on it](../design-choices/submodules.md#identify-and-the-mistake) ended up not meeting it. Reopening 1.8mm means re-deriving the gate.

#### what 0.6mm costs

| | APH0630 | APH0624 | |
| --- | ---: | ---: | --- |
| height | 2.8mm | 2.2mm | -21% |
| DCR | 68mΩ | 101mΩ | |
| loss at the 2.02A worst case | 0.277W | 0.412W | +0.135W onto the buck's pour |
| Isat margin vs the 2.47A peak | 1.85x | 1.34x | |
| Irms margin vs ~1.7A actual | 2.3x | 1.48x | |
| LCSC stock | 59,200 | 1,500 | limits build size |

The cost is stock: 1,500 pieces at 2 per tile is 750 tiles.

That's enough for one builder and thin for something other people are meant to build. Same single-source situation as [the pogo connectors](../chips.md).

Isat is still better than what was written down. The big buck notes assumed a 3A part and 3.32A beats that, it just gives back most of what A had over it.

#### result

L2 and L3 both -> APH0624T100M, LCSC C19634013.

Same land pattern, so [the one-part-for-both reasoning](#the-l2-question-one-part-or-two) still holds: one BOM line, one setup fee, and L2 is still way over-specced (3.32A Isat vs a 0.77A peak).

Keep the 4.8mm z-clearance anyway. It costs nothing, and it's what makes APH0630 a stuffing-level fallback if the 1.5k stock runs out (which i expect to actually need).

the original search weighted height low.

With height up, the catalogue search should be redone, since there may be a flat-and-wide part outside the APV family that beats this. Flat plus high current means more core area, and area is cheap now. That's a sourcing pass.

### To do
- [ ] L2 = L3 = APH0624T100M, LCSC C19634013 (stuffing change from C5349698, same footprint `Inductor_SMD:L_APV_APH0630`)
- [ ] Re-run the catalogue search with height weighted up, looking for flat-and-wide outside APV
- [ ] Second-source APH0624 or accept APH0630 as the stuffing fallback (1.5k stock)
- [x] LCSC / MPN / Manufacturer fields set to match the rest of the BOM. The parts-without-sourcing count is now 41, and what's left is the deliberate exclusions (VoidSwitch, DNP, mechanical) plus R30/R31
- [x] APH0630 datasheet pulled in, see [datasheets](../datasheets.md)
- [ ] Confirm at layout that both land patterns clear the buck's copper pour without eating it, because the pour *is* the heatsink on this package
- [ ] Leave 4.8mm of z-clearance over the footprint so the taller APH0650 stays a stuffing option
- [ ] Place L2 and L3 apart and rotate one 90$^\circ$ to the other
    - Identical parts in the same orientation maximise mutual inductance
    - L3's ripple coupling into L2, which heads the sensor supply chain, is the direction to design against
    - The datasheet gives no leakage-flux number
- [ ] [chips](../chips.md) needs a BOM line for the inductors (like the level shifter, they've never had one)

## 3V3 LDO: TLV76733DRVR (U7)

3.3V for MCU + hall sensors + mux, from BS+ so it exists pre-PD.

### Revisit: the as-built part is a TLV76733

This section was written for the XC6220B331MR (Torex). The as-built part is the TLV76733DRVR (TI, LCSC C2848334, datasheet in [datasheets](../datasheets.md)), and [Review F14](../review/schematic-review-2026-08-08.md) caught the mismatch.

| | XC6220B331MR | TLV76733DRVR |
| --- | --- | --- |
| package | SOT-25, 5-pin, no pad | WSON-6 2x2mm, exposed pad and thermal vias |
| enable | CE, 6.0V ceiling | EN, 16V ceiling |

The swap is better on every axis that matters here, and three earlier statements no longer hold.

#### 1. Thermal: the constraint mostly goes away

R$\theta$JA went from 166.67 to 77.7$^\circ$ C/W (TI's DRV figure, the exposed pad does the work). Same Pd = 1.7x Iout:

| Iout | Pd | TJ @ 25$^\circ$ C | TJ @ 40$^\circ$ C | *(was, XC6220 @25$^\circ$ C)* |
| --- | --- | --- | --- | --- |
| 250mA | 0.425W | 58$^\circ$ C | 73$^\circ$ C | *96$^\circ$ C* |
| 400mA | 0.68W | 78$^\circ$ C | 93$^\circ$ C | *138$^\circ$ C* |
| 500mA | 0.85W | 91$^\circ$ C | 106$^\circ$ C | - |
| 640mA | 1.09W | 110$^\circ$ C | 125$^\circ$ C <- ceiling | - |

The 400mA load budget now sits at 78$^\circ$ C (was 138$^\circ$ C). The ceiling moves from ~250mA to ~640mA at 40$^\circ$ C ambient, so the 400mA budget has 1.6x margin instead of running 1.6x over.

That removes the survival case for [bank-gating the hall sensors](keys.md#sensor-bank-power-gating). That section says gating was needed to survive, which was true against the XC6220.

Against the TLV767, 30 sensors at 270mA is 35$^\circ$ C of rise, so gating would only save power.

#### 2. The output-noise gap is closed

The XC6220 datasheet has no output noise spec, so the low-noise claim had no evidence behind it with the ADC chain downstream. TI publishes both:

- Output noise: 60 uVRMS
- PSRR: 70 dB @ 1 kHz, 46 dB @ 1 MHz, with curves vs IOUT, VIN and CFF

What that buys, against an 806 uV LSB:

| | |
| --- | --- |
| output noise | 60 uVRMS = 0.07 LSB |
| PSRR at the clean buck's 400kHz | ~50 dB |
| 20mVpp of buck ripple reaches the rail as | ~60uV |

The "[not characterised end-to-end](#clean-buck-tps54302-u5)" flag is closed. The ADC path is now characterised for impedance/timing ([the settling analysis](keys.md#what-the-rp2350-side-contributes-and-it-is-not-what-i-assumed)) and supply noise.

The only unquantified item left is ADC_AVDD ([Review F6](../review/schematic-review-2026-08-08.md), not answered yet).

#### 3. Dropout is much worse than documented, but fine

"110mV worst-case dropout at 1A -> ~15x margin" was the Torex number. TI's is 0.9V typ / 1.4V max at 1A in the DRV package, 13x worse. It still doesn't bind, but the margin is nowhere near 15x:

| worst case | |
| --- | --- |
| VBUS min | 4.75V |
| Q1 Rds(on) | ~75mV |
| BS+ | ~4.68V |
| available | 4.68 - 3.3 = 1.38V |
| dropout at the real 400mA load | ~0.56V max, scaled from the 1A figure |
| margin | ~2.5x, documented as 15x |

At the full 1A rating the available 1.38V is below the 1.4V max dropout.

#### Other differences

- C24 = 1uF / C23 = 4.7uF meets TI's requirements: CIN $\geq$1uF, COUT 1-220uF, ESR 2-500mΩ.
- The old "pairing Torex characterises" no longer applies.
- EN has real margin. R12 (0Ω) ties EN->BS+, and the TLV767's VEN takes 16V (abs max 18V) against BS+'s 5.95V worst case.
- The XC6220's CE ceiling was 6.0V, the same number as the [accepted 5.95V risk](#accepted-risk-595v-on-a-60v-part) on the ideal diode. Now only U9 sits against 6.0V.

#### To do
- [ ] [chips](../chips.md) still lists XC6220B331MR with the SOT-25/CE description
- [ ] [schematic-checklist](../schematic-checklist.md) says "5-pin SOT-25 with a CE pin"
- [ ] [keys](keys.md#sensor-bank-power-gating): re-derive the gating rationale
- [ ] [design-choices/power](../design-choices/power.md#33v-ldo) selected the XC6220B332MR (300mA, SOT-23-3), a *third* part
    - it also scored "output noise" at weight 10 against an unpublished number

## Ideal diode: LM66100 (U9)

ORs the clean buck's 5V onto shared BS+ with a small drop, and blocks reverse current from BS+ back into the buck.

### What is it actually blocking?

U9 does rail sequencing as well as OR-ing.

Pre-PD, Q1 is on so BS+ ~ VBUS ~ 5V, Q2 is open so PD+ is dead, and U5's EN (from U11B) is low so +5VA is 0V. Without U9, BS+ has a path straight through the dead buck:

```
BS+ (5V) ──► +5VA ──► L2 ──► U5 SW node
 │
 high-side FET body diode (anode SW, cathode VIN)
 ▼
 U5 pin 3 = PD+
```

The TPS54302's high-side FET is N-channel with drain on VIN and source on SW, so its body diode conducts SW -> VIN. The low-side body diode (GND->SW) doesn't shunt it away.

PD+ would sit at ~4.3V before PD has negotiated anything, charging U6's input, the four per-side FET sources and all of PD+'s bulk from the USB port at attach.

So U9 stops the bootstrap rail backfeeding the HV rail through the converter that's supposed to be off.

After the [U5 revisit](#revisit-2026-08-20-the-first-handoff) the buck idles in dropout instead, and U9 is still what stops BS+ pushing back into it.

The mirror case is Q1's. Post-PD its body diode (anode BS+, cathode VBUS) is reverse-biased at BS+ 5.05V vs VBUS 20V.

A plain Schottky would block this too. The *ideal* part buys ~0.4V of BS+ headroom and ~0.11W at 300mA.

That doesn't matter here: the LDO has ~1.6V of headroom either way, and with no PD, BS+ comes from Q1 without going through U9.

The ideal part is used because SC-70-6 is smaller and cheaper than an SMA Schottky.

### Re-select: MAX40203 → LM66100

MAX40203 (C5668579) was replaced by LM66100DCKT (C2832141), mostly for stock and packaging.

- Stock was the trigger: 879 units from one listing at \$0.77, against 1123 at \$0.17.
- WLP-4 0.35mm chip-scale carried an open fab question: does the assembly tier place 0.35mm WLCSP, and what trace/space (maybe via-in-pad) does it force on the stack-up? SC-70-6 deletes it.
- The old goal line's "near-zero drop" never matched the part. 52mV typ at 200mA is ~260mΩ, worse than the LM66100's 110mΩ max at 5V.
- IQ is 150nA against 300nA, so the idle-tile argument that picked MAX40203 over MAX40200 still holds.

Abs max is 6.0V on both. U9 only carries current *post*-PD, when it feeds the LDO (~300mA). Pre-PD, BS+ comes from Q1 (AO3401A, ~4A) and U9 is reverse-blocking, carrying nothing.

### Result / parts (as-built)

| pin | net | note |
| --- | --- | --- |
| 1 VIN | `+5VA` | C41 1uF local (datasheet section 10 C_IN) |
| 2 GND | GND | |
| 3 CE | BS+ via R15 0Ω | section 8.3.2 Always-ON RCB: *"By connecting the CE pin to VOUT, this allows the comparator to detect reverse current flow."* |
| 4 N/C | GND | *"can be tied to GND or left floating"* |
| 5 ST | R83 100kΩ -> +3V3, and `BS+ SRC` to a GPIO | open-drain status |
| 6 VOUT | BS+ | |

CE is active-low, so tying it to GND enables the part as a plain load switch with no reverse blocking.

BS+ then backfeeds through the dead buck into PD+ as described above, with no visible symptom since BS+ stays live and the LDO runs.

The ST pull-up goes to +3V3. TI's Figure 14 pulls it up to VOUT because the logic sits at VOUT level.

Here VOUT is BS+ at ~5V and RP2350 GPIO abs max is IOVDD+0.3 = 3.6V. ST is open-drain, so the pull-up rail sets the logic level.

### `BS+ SRC`: what the status pin buys

ST is low when the device is disabled, Hi-Z when enabled. In RCB mode:

- ST low -> reverse-blocking -> `+5VA` is *not* feeding BS+ -> running off VBUS through Q1 (pre-PD)
- ST high -> conducting -> the clean buck is feeding BS+ (post-PD)

That reads out in hardware which side of the handoff BS+ is on, which helps when debugging cold-start problems. It's also the safety interlock for the submodule power question, see [submodules](../design-choices/submodules.md).

Named `BS+ SRC` because it reports which source is feeding BS+.

### Accepted risk: 5.95V on a 6.0V part

BS+ tracks VBUS until Q1 opens, so BS+max = the comparator's UTP = 5.95V, against LM66100's 6.0V abs max and 5.5V *operating* max.

That leaves 50mV of margin on three pins (VIN, VOUT, CE), and the risk is accepted.

LTP has to be at least 5.68V to clear vSafe5V's 5.5V ceiling plus the +/-157mV error budget, and UTP sits above LTP by the hysteresis, so UTP is always above 5.5V.

Tuning the divider or hysteresis can't change that, and external parts don't help:

- Series element: at 5.95V no current flows through U9, so a series element drops nothing there, and where current does flow it only costs headroom.
- Shunt clamp: the window between the highest legitimate BS+ (5.95V) and abs max (6.0V) is 50mV, narrower than any zener or TVS tolerance (+/-5% alone).

The risk is accepted because 5.95V is inside the 6.0V abs max and the exposure lasts a few ms during the PD ramp.

C45's gate soft-start on Q1 limits di/dt, which damps inductive overshoot. The remaining exposure is ringing past 6.0V.

If this ever needs closing, only a >6V part does it:

| part | LCSC | |
| --- | --- | --- |
| `TPS2120` | C1850326 | 2.8-22V, 3A, 62mΩ, DSBGA-20 1.5x2mm, \$1.23 |
| `LM74800Q` | C3215600 | 3-65V, controller + external FET |

TPS2120's footprint is actually smaller than SC-70-6, but it puts me back in chip-scale, which is what the swap was partly done to escape.

### Notes / gotchas
- The handoff dip is bounded. `VON = -80mV` worst case means U9 only conducts once VOUT falls 80mV below VIN.
- At the trip BS+ is ~5.93V and +5VA is 5.08V, so U9 stays off until Q1 opens and BS+ droops to ~5.00V. With C24's 1uF and ~300mA of LDO load that takes ~3.1us.
 - That 3.1us only holds when +5VA is *already up*. With U5's VIN on PD+ it wasn't at the first handoff (the gap was $\geq$6ms against ~65us of holdup).
 - U5's VIN is on VBUS now, so it's true as written, see the [clean-buck revisit](#revisit-2026-08-20-the-first-handoff).
- [Checklist section 3](../schematic-checklist.md)'s "hold-up caps on bootstrap to cover the us comparator->buck handoff" comes from this number.
- No chatter. Steady-state drop once conducting is `I * RON` = 33mV at 300mA, and VOFF's window is 0-80mV *positive*.

## Reference: TLV431 (U10)

Stable 1.24V for the detector to compare against, alive the instant VBUS exists.

### Math: bias resistor (R21 = 20kΩ from VBUS)

$$
I_{K(5\text{V})} = \frac{5 - 1.24}{20\text{k}} = 188\,\mu\text{A}
$$

$$
I_{K(20\text{V})} = \frac{20 - 1.24}{20\text{k}} = 938\,\mu\text{A}
$$

The floor that matters is IK(min) = 80uA MAX for C/I grade (the front-page "80uA typical" is misleading, Table 5.5 says 55 typ / 80 max). 188uA is 2.35x that max at the worst-case low supply.

### Notes / gotchas
- VKA abs max is 7V against a rail that reaches 20V. R21 is all that protects this part from the 20V rail. Put a note on the schematic.
- C37 = 1nF on the cathode is questionable. Figure 5-18 shows an unstable band at VKA=VREF from roughly 6nF to 400nF, and 1nF is below that, so it should be stable.
- Those boundaries are read visually off a log-log plot though, and are only good to about a factor of 2.
 - Cheapest fix: make C37 a DNP footprint and leave it empty, which is what the datasheet recommends anyway.
 - If it stays, scope +1V24ref for oscillation at both 5V and 20V.
- R27 (0Ω) straps REF->cathode for the plain 1.24V two-terminal config.
- R28 is a DNP footprint for a future divider. In this config REF can't float, so the "REF needs $\geq$0.5uA" requirement is met automatically.

## Threshold detector: LM2903 (U11)

### Goal
Decide "VBUS is still vSafe5V" vs "VBUS has been negotiated up" entirely in hardware, and drive Q2's gate and Q3's base. As built it also drives the clean buck's enable, which the U5 revisit removes.

### Datasheet refs
- TI SLCS005AH. Supply 2-30V (non-B), covers 5-20V from VBUS directly.
- Output is open-drain NPN, and its abs max (36V) doesn't depend on VCC, which is what legally lets one channel's output ride VBUS while the other rides 3V3.
- VIO 15mV max full-range (non-B). IIB 500nA max. Response 0.3-1.3us.

### Math: divider and trip

R30 35.7kΩ / R31 10kΩ off VBUS (both +/-0.1%), hysteresis from R22 5.1kΩ and R46 1MΩ. The divider ratio $k$ and the feedback fraction $f$:

$$
k = \frac{R31}{R30+R31} = \frac{10}{45.7} = 0.21882
$$

$$
f = \frac{R22}{R22+R46} = \frac{5.1\text{k}}{1.0051\text{M}} = 0.005074
$$

Hysteresis is on the reference side: R22 from the +1V24 ref to U11A's + input, R46 from U11A's output back to that node:

$$
\text{out LOW:}\quad V_+ = 1.24(1-f) + 0.1f = 1.23422\,\text{V}
$$

$$
\text{out HIGH:}\quad V_+ = 1.23371 + f \cdot V_{\text{BUS}}
$$

$$
\text{falling:}\quad k \cdot V = 1.23422 \to \text{LTP} = 5.640\,\text{V}
$$

$$
\text{rising:}\quad k \cdot V = 1.23371 + f \cdot V \to \text{UTP} = \frac{1.23371}{k-f} = 5.772\,\text{V}
$$

The band is 132 mV.

### The margin question

Two ceilings bracket this trip, and they aren't symmetric:

- vSafe5V max (USB-C) is 5.5V. Going over it trips early: Q1 opens, Q2 closes, PD+ = 5.5V, and the LDO still has 2V of headroom, so it degrades gracefully.
- LM66100 abs max (any pin to GND) is 6.0V. BS+ peaks at UTP because Q1 holds it there until the trip, so going over damages the part.

That puts the margin on the 6.0V side, and the old 44.2k/12.2k put 181mV on the graceful side and 52mV on the destructive one.

| | LTP | UTP | vs 5.5V | vs 6.0V | band |
| --- | :---: | :---: | :---: | :---: | :---: |
| ~~44.2k / 12.2k, R22 10k~~ | 5.681 | 5.948 | 181mV | 52mV | 267mV |
| 35.7k / 10k, R22 10k | 5.615 | 5.877 | 115mV | 123mV | 261mV |
| 35.7k / 10k, R22 5.1k | 5.640 | 5.772 | 140mV | 228mV | 132mV |

The divider is re-centred and the hysteresis narrowed. 12.2kΩ doesn't exist (E96 has 12.1k and 12.4k), so the old BOM line was unbuyable.

35.7k/10k is the nearest pair that exists in +/-0.1%, and it moves the band toward the middle of the window.

The 267mV band was also using over half the 500mV window between the two limits. There was no room to widen it, and narrowing it adds margin on both sides with one resistor.

Dropping R22 instead of raising R46 also halves the reference-side source impedance, which cuts the IIB term.

### Error budget

With TLV431B (+/-0.5%) and +/-0.1% divider resistors:

| Source | On the trip point |
| --- | --- |
| LM2903 VIO 15mV / k | +/-68.6mV |
| TLV431B VREF +/-0.5% / k | +/-28.3mV |
| IIB 500nA * (35.7k // 10k = 7.81k) / k | +/-17.9mV |
| IIB 500nA * (R22 // R46 = 5.07k) / k | +/-11.6mV |
| R30/R31 at +/-0.1% | +/-5.6mV |
| linear worst case | +/-132mV |

| | worst case, linear | limit |
| --- | --- | --- |
| LTP | 5.640 - 0.132 = 5.508 V | above 5.5 |
| UTP | 5.772 + 0.132 = 5.904 V | below 6.0 |

Both limits hold at linear worst case. The old values missed both, and the UTP miss was an abs-max violation. VIO dominates, so if this ever needs more margin it wants a lower-offset comparator.

### Parts

| Ref | Value | LCSC | Stock | Note |
| --- | --- | --- | --- | --- |
| R30 | 35.7kΩ +/-0.1% +/-25ppm | `ARG02BTC3572` C2681604 | 8,000 | |
| R31 | 10kΩ +/-0.1% +/-25ppm | `ARG02BTC1002` C2902636 | 20,585 | same family |
| R22 | 5.1kΩ +/-1% | `0402WGF5101TCE` C25905 | 11.0M, Basic | was 10kΩ. E24 not E96: R22 only sets the hysteresis fraction, and the E96 4.99k equivalent is Extended |
| R46 | 1MΩ | *(unchanged)* | | |

### Notes / gotchas
- VCC = VBUS (pin 8).
- U11B taps the raw +1V24ref (pin 6) with no hysteresis, while U11A taps the R22/R46 node. As built it enables U5 at 1.24/k = 5.667V, *inside* U11A's 5.640/5.772V band. After the U5 revisit its output is NC and this stops mattering.

## Q1: VBUS→BS+ switch (AO3401)

Feeds BS+ from raw VBUS below the trip. Default ON with no drive present (that's what lets a cold tile get its first 5V), fully OFF above the trip.

### Math: the off-state divider
The gate is pulled to GND by R35 1MΩ and pulled to VBUS by Q3 through R36 10kΩ:

$$
V_{\text{gate(off)}} = V_{\text{BUS}} \cdot \frac{1\text{M}}{1\text{M} + 10\text{k}} = 0.990 \cdot V_{\text{BUS}}
$$

$$
V_{\text{gs(off)}} = -0.0099 \cdot V_{\text{BUS}} = -0.20\,\text{V at } V_{\text{BUS}} = 20\,\text{V}
$$

Vgs(th) min is -0.5V, so -0.20V is a clean off with 2.5x margin. That's why R35 went 100k->1M. At 100k the divider gave 0.909 * VBUS -> Vgs ~ -1.8V, past the -1.5V worst-case threshold, and Q1 leaked VBUS into BS+.

### Math: on-state
At VBUS = 5V the gate is at GND via R35, so Vgs = -5V against Vgs(th) max -1.5V (worst of the two conflicting AO3401A datasheets), which is 3.5V of overdrive. RDS(on) at that overdrive is ~75mΩ max (clone sheet). At 1.5A that's 169mW.

### Notes / gotchas
- Vgs abs max is +/-12V and Q1 only ever conducts below ~6V, so in normal operation Vgs never gets past -5.95V. No clamp needed for that.
- Single-fault case though: if Q3 loses base drive while VBUS is at 20V, R35 pulls the gate to GND and Vgs = -20V, way past +/-12V. A BZX84C10 gate-source clamp closes that off. Add it.
- The two AO3401A datasheets in the folder disagree (Vgs(th) max -1.3V vs -1.5V, RDS(on) 50 vs 65mΩ, IDM -27A vs -19A). LCSC doesn't guarantee which die you get, so everything above uses the worse number of each pair.

## Q2/Q3/D4: VBUS→PD+ switch (AO4407A + BC857 + BZX84C10)

### Goal
Connect VBUS to the HV rail above the trip. Default OFF. Carries full port current, up to ~4A at 20V under the 80% rule.

### Math: gate drive
U11A's open-drain output sinks node X (shared by R29/R32/R33/R46). R32 100kΩ pulls node X to VBUS, and R29 10kΩ sits between node X and Q2's gate.

- Off (U11A released): node X -> VBUS, Vgs ~0
- On (U11A sinking): node X -> ~0.1V, so Vgs -> -VBUS, clamped by D4

D4 BZX84C10 (anode at gate, cathode at VBUS) clamps Vgs at -9.4 to -10.6V. AO4407A's abs max is +/-25V, so the clamp isn't strictly needed on this FET (unlike the AO3401A positions). It costs nothing and bounds the gate drive.

Sink current with the zener conducting at VBUS = 20V:
| | |
| --- | --- |
| through R29 | (20 - 10.6 - 0.1)/10k = 0.93 mA |
| through R32 | (20 - 0.1)/100k = 0.20 mA |
| total | ~1.13 mA against LM2903 IOL 6mA min |

RDS(on) at Vgs = -10V is 13mΩ max. At 4A that's 208mW in SOIC-8, comfortable.

### Math: soft-start
C44 = 100nF gate->drain (Miller), with R29 10kΩ:

$$
\tau = 10\text{k} \cdot 100\text{n} = 1\,\text{ms}
$$

So PD+ ramps over roughly 1-3 ms.
That's the soft-start into the downstream bulk. It matters because USB caps a sink at 10uF at the connector before attach, so anything bigger has to come up behind a controlled ramp.

[implementation](implementation.md) says "C44 + C45, 1nF each", but as-built C44 is 100nF (C45 is 1nF). 100nF is the better value, since 1nF would give a 10us ramp, which is nearly a hard switch into the PD+ bulk.

### Q3 (BC857 PNP)
Emitter at VBUS, base pulled to VBUS by R47 100kΩ (keeps Q3 off when U11A isn't sinking), driven from node X through R33 10kΩ. When U11A sinks node X, Q3 pulls Q1's gate up through R36.

## HV per-side switches: picking the FET

Four per-edge switches plus NPN level-shifters, per [checklist section 3](../schematic-checklist.md). Nothing is drawn yet, so this is a design decision.

The gate-drive topology and passive values already exist in [the FET research](../research/fet-switching-and-gate-drive.md) (section "Switches 3-6"). What was missing was the FET itself, because it couldn't be sized until the per-edge current budget existed.

### Identify

The research left an explicit question: *"does any single edge realistically carry the full 4-5A ceiling continuously, or is that ceiling a shared/rare/transient case?"* It called that "the single biggest lever" on whether SOT-23 works. The 4-5A number was inherited from the old "80% of a 5A USB port" framing and was not derived per edge.

[The connector decision](../design-choices/module-connectors.md#revisit-i-picked-a-real-connector-and-it-killed-the-custom-cutout-idea) settles it. Each edge is 4x 1A PD+ contacts and 4x 1A GND contacts:

| | value | where from |
| --- | --- | --- |
| Hard ceiling per side | 4A | 4 HV contacts * 1A, the connector's own rating |
| Design target, continuous | $\geq$2A | 50% derate on the contacts (and what i actually want to guarantee) |
| What 2A buys at 9V (the default) | 18W ~ 3.6 tiles downstream | ~5W/tile |
| What 2A buys at 20V | 40W ~ 8 tiles downstream | same |
| Realistic single-tile draw | 0.25A @20V -> 0.56A @9V | ~5W/tile |

So the switch has to do 2A continuous, and ideally shouldn't die first if someone pushes the connector to its full 4A. If the FET fails below the connector rating, the FET is the weak link and firmware OCP is all that prevents a fire.

### The thermal axis

The research says "AO3401A is fine at 1-2A". That's true at the datasheet's R$\theta$JA, which is measured on a 1 in$^2$, 2oz copper reference board (`AO3401A-pfet.pdf` p.1, Note A/D). There are four of these at the board edges, in the same region the connectors and key field are already fighting over.

Redoing it with the worse of the two conflicting AO3401A sheets (65mΩ at Vgs=-10V) and iterating for RDS(on) tempco (~+0.5%/$^\circ$ C, so the number you start with isn't the one you end at):

| R$\theta$JA | what that assumes | Tj @ Ta 25$^\circ$ C | Tj @ Ta 40$^\circ$ C |
| --- | --- | :---: | :---: |
| 125$^\circ$ C/W | the datasheet's 1 in$^2$ reference board | 63$^\circ$ C | 78$^\circ$ C |
| 200$^\circ$ C/W | realistic edge copper, 4 parts sharing it | 95$^\circ$ C | 110$^\circ$ C |

110$^\circ$ C against a 150$^\circ$ C limit, with RDS(on) already ~35% above its cold value, in a keyboard with 30 RGB LEDs in it. At the connector's full 4A it doesn't converge at all: 1.04W cold in a SOT-23 drives Tj up, which drives RDS(on) up, which drives Tj up. That means AO3401A can't survive the connector's full rating.

### Select

AO4407A * 4, the part already at Q2.

SOT-23 can't fix the thermals: AO3401A (C15127, 47mΩ@10V) is already about as good as the class gets, and paralleling two per edge only reaches ~32mΩ effective while keeping the +/-12V Vgs problem. The TPS1663 eFuse (~\$6/tile) lost the [original discrete-vs-eFuse call](../design-choices/power.md#hv-per-side-switches-4-per-tile) on cost, which is unchanged.

### Result

Q4-Q7 = AO4407A (C2841482), SOP-8.

Thermals at the conservative 13mΩ and SOP-8's ~62$^\circ$ C/W:

| current | P | Tj @ Ta 25$^\circ$ C |
| --- | --- | :---: |
| 2A (design target) | 0.052W | 28$^\circ$ C |
| 4A (connector ceiling) | 0.21W | 38$^\circ$ C |
| 8A (double the connector) | 0.83W | 77$^\circ$ C |

Drop across the switch at 2A falls from ~176mV to 26mV, irrelevant even on the 9V rail.

It costs \$0.26/tile and adds no BOM lines (4x \$0.099 vs 4x \$0.035), since Q2 is already this exact LCSC part.

With AO4407A the +/-12V gate problem no longer applies.

AO3401A's +/-12V Vgs abs max against a 20V source was the main hazard with the earlier part: every AO3401A position was only safe because of its zener, and without it the first PD negotiation above ~12V would destroy the gate oxide.

AO4407A is +/-25V with 5V of margin unclamped, so the four BZX84C10 are no longer required.

AO4407A also has much more SOA room. The soft-start ramp puts a computed 38.7W instantaneous peak through the FET, which the research said had to be checked against the SOA graph before R_soft/C_soft were final.

### Gate drive values

The [FET research](../research/fet-switching-and-gate-drive.md) gave `R_pu(Gate-Source) = 39kΩ` and `R_soft = 470kΩ` between the NPN collector and the gate. Those values don't turn the switch on.

With the NPN saturated, R_pu and R_soft form a divider on the gate node:

$$
V_{\text{gate}} = \text{PD+} \cdot \frac{R_{\text{soft}}}{R_{\text{pu}} + R_{\text{soft}}} = \text{PD+} \cdot \frac{470}{509} = 0.923 \cdot \text{PD+}
$$

$$
V_{\text{gs}} = V_{\text{gate}} - \text{PD+} = -0.077 \cdot \text{PD+}
$$

At 9V (the default) Vgs is -0.69V, nowhere near on. At 20V it's -1.53V against AO4407A's Vgs(th) of ~-1.8V, which is marginal at best.

The ratio is inverted: R_pu has to be much larger than R_soft. (The research's zener-current figure, `(20 - 10.6)/39k`, also assumed the gate reaches the clamp, which it can't with 470k in the path to ground.)

#### Corrected values

I want Vgs $\geq$95% of PD+ and a ~1ms ramp.

$$
\frac{V_{\text{gs}}}{\text{PD+}} = \frac{R_{\text{pu}}}{R_{\text{pu}} + R_{\text{soft}}} \to R_{\text{pu}} \approx 20 \cdot R_{\text{soft}}
$$

$$
\tau_{\text{on}} = (R_{\text{pu}} // R_{\text{soft}}) \cdot C_{\text{soft}} \approx R_{\text{soft}} \cdot C_{\text{soft}}
$$

$$
t_{\text{ramp}} \approx 2.2 \cdot \tau_{\text{on}}
$$

| | value | why |
| --- | --- | --- |
| R_pu (gate->source) | 100kΩ | ratio 100/104.7 = 0.955 |
| R_soft (NPN collector->gate) | 4.7kΩ | $\tau$_on = 4.49k * 100n = 0.45ms -> t_ramp ~1ms |
| C_soft (gate->source) | 100nF | 48x the AO4407A's ~2.1nF Ciss, so the ramp is set by the parts |
| Rb (GPIO->base) | 10kΩ | Ib ~253uA, BC847B hFE min 110 -> 28mA capability vs 4.3mA peak needed |
| Rbe (base->GND) | 100kΩ | keeps the NPN off when the GPIO floats. BC847 ICBO $\leq$0.1uA * 100k = 10mV, far below Vbe. Same role as R47 on Q3 |

That gives Vgs = -0.955x PD+. At 9V that's -8.6V (AO4407A specs 9.5mΩ at -10V, so ~10.3mΩ here, no real penalty). At 20V it's -19.1V, 76% of the +/-25V abs max.

Sanity check on the ramp: the downstream tile has roughly 54uF of PD+ bulk, so `I = C·dV/dt = 54u * 9/1ms ~ 0.5A` inrush.

Quiescent draw with a switch on is `PD+/(R_pu + R_soft)` = 86uA at 9V, 191uA at 20V. For 4 edges that's 0.34-0.76mA, nothing against 270mA of sensors.

#### Dropping the BZX84C10 clamps

Cutting all four, for two reasons (the second decides it):

- AO4407A is +/-25V, so the clamp was already downgraded from mandatory to margin when the FET changed. Unclamped worst case is -19.1V, 76% of the rating.
- At the 9V default Vgs is -8.6V, 35% of the rating. The clamp only does anything in the 20V case, which is already behind an explicit firmware flag and a "don't hot-unplug" warning. Spending ~32mm$^2$ to protect an opt-in mode, on a board where footprints are the binding constraint, isn't worth it.

#### Open: turn-off is ~20x slower than turn-on

Turn-off discharges C_soft through R_pu alone, `τ_off = 100k * 100n = 10ms`. Since the on-ratio *requires* R_pu ~20x R_soft, that asymmetry can't be tuned out. A parallel diode across R_pu would fix it but would also short out R_pu in the on-state, so that's out too.

So the FET spends ~11ms in its linear region, peaking near `I * V/4 ~4.5W` at 2A/9V. Against SOP-8's ~5-15$^\circ$ C/W *transient* thermal impedance at 10ms that's a 20-70$^\circ$ C rise, survivable, and there's no fast-trip requirement now that [OCP is gone](../design-choices/power.md#re-decision-does-this-need-per-edge-ocp-at-all).

Not verified: a proper check needs the SOA curve.

### The body diode: an open switch only blocks *outbound*

This applies to every MOSFET and changes what "boundary switches stay open" buys. The [power design-choice](../design-choices/power.md#per-side-control) reads as though an open switch isolates both directions, which it doesn't.

Every MOSFET has an intrinsic body diode across source-drain that the gate can't control. For a P-channel (N body, P+ source/drain) it's anode at drain, cathode at source:

```
         ┌────────┐
PD+ ─────┤ S    D ├───── HV_edge
         │ ◄───── │   body diode: anode D, cathode S
         └───┬────┘
             G
```

Turning the gate off stops the *channel*. The diode still blocks PD+ -> HV_edge (correct, the supply can't reach the load) and still conducts HV_edge -> PD+ whenever the edge sits ~0.7V above the local rail.

Both tiles at a joint have identical parts wired identically, so both anodes land on the shared edge net:

- Both off: nothing flows. Both anodes are on HV_edge, nothing drives it, the diodes oppose, and the net floats.
- A on, B off: A powers B through B's body diode, bypassing B's open switch. B drops ~0.7V and dissipates ~0.39W in its own diode at 0.56A.
- Both on: normal, the 13mΩ channel shunts the diode entirely.

So the partitioning only works if both sides of a boundary are open. A tile can't unilaterally refuse power from a neighbour that decided to send it. Two sources at different voltages still can't fight, since that case has both boundary switches open.

I'm leaving it alone. True bidirectional blocking needs two FETs back-to-back (common-source, diodes opposing). Here that's 4 more AO4407A (~\$0.40/tile) plus a gate drive referenced to a floating shared source, to defend against a case that only happens if firmware enables a switch toward a differently-powered region.

The body diode puts two requirements on the rest of the design:

- **!firmware-note!** Firmware must turn an edge switch OFF when the neighbour disappears.
- If an edge is left on after a tile is yanked, plugging a new tile in there is a hard hot-insert: the new tile's PD+ bulk charges through its own body diode with no soft-start in the path, because the sender's ramp finished long ago.
- The intended sequence is switches default OFF -> detect neighbour on the Rx line -> *then* enable with soft-start. That's why the [4.7k Rx pull-down](mcu.md#rp2350-e9-and-the-neighbour-detect-pull-downs) is required.
- The current sense has to be bidirectional. Current through R_sense flows outbound when this tile is sourcing and inbound through the body diode when it's receiving. A unidirectional sense amp reads zero for half of normal operation. This is now a hard requirement on the still-unpicked amp.

### Notes / gotchas

- R_sense stays 25mΩ. Across 0-4A it drops 0-100mV, which into a gain-20 sense amp is 0-2.0V on a 3.3V ADC, reading 1.0V at the 2A target. Keep the $\geq$0.5W rating.
- The `4A per-edge` figure is dead everywhere it appears. [chips](../chips.md) and [checklist section 3](../schematic-checklist.md) both still carry it plus the AO3401A * 4 assignment, so both need the same edit.
- the current-sense amplifier is next up. The research specifies R_sense feeding *"an external high-side current-sense amplifier (not specified here)"*, and nothing has ever been picked.
- The [discrete-over-eFuse decision](../design-choices/power.md#hv-per-side-switches-4-per-tile) was made explicitly accepting *"no automatic hardware OCP; firmware OCP via ADC instead"*, so killing the sense path would take away the argument it won on.
- This is the last unpicked part in the per-side switch block.

## Backfeed diodes: LM74700-Q1 (D1/D2)

### Goal
One per port, OR'ing each port's raw VBUS onto the shared internal `VBUS` node so two ports at different negotiated voltages can't backfeed each other.

As built they sit *upstream* of the VBUS->PD+ path: `VBUS1 →D1→ VBUS ←D2← VBUS2`, and Q2 then takes the merged `VBUS` node to PD+ (checked against the netlist).

That matters because `VBUS` is also U11's VCC, R21's TLV431 bias and Q1's source, so these parts are in circuit from the instant a cable is plugged in at vSafe5V.

Anything replacing them has to work at 5V, and that eliminated the obvious candidate.

### Math: thermal, as a function of tile count
VF max at 5A is 0.70V. Dissipation scales with how much of the array one cable is feeding:

| Tiles fed | Load @20V | Diode current | VF (approx) | P | Verdict |
| --- | --- | --- | --- | --- | --- |
| 1 | 7W | 0.35A | ~0.45V | 0.16W | fine |
| 4 | 28W | 1.4A | ~0.55V | 0.77W | fine in SMC |
| 8 | 56W | 2.8A | ~0.62V | 1.7W | getting warm |
| max (80% of 5A) | 80W | 4.0A | ~0.65V | 2.6W | too much |
| hardware bound | 100W | 5.0A | ~0.64V | 3.2W | Tj ~190$^\circ$ C, dead |

The footprint as built is `D_SMC`. [chips](../chips.md) says SMA, so the doc needs fixing, the board is right. SMC has much lower $\theta$JA, which is what makes the 4-to-8-tile range workable at all.

### Re-select: SS54 → LM74700-Q1

Firmware limits the estimated budget to 80W, but the hardware is designed to withstand 5A, matching [the 5A bound](../design-choices/pcb-stackup.md#the-5a-bound-is-the-number-that-matters) that already sizes the copper. That makes the bottom row of the table a hard fail: 3.2W in an SMC at 45$^\circ$ C/W in a 45$^\circ$ C tile lands past 190$^\circ$ C.

#### Gates

- 5A continuous. The policy says withstand, and a dead short downstream is bounded by the source at 5A for as long as the fault lasts.
- Operates at 4.5-20V (these conduct at vSafe5V).
- Rated $\geq$24V. [The HV-path rule](../design-choices/power.md#hv-per-side-switches-4-per-tile): 20V + ~20%, on a hot-unpluggable rail with an inductive cable.

#### Why not the alternatives

- TPS2120 power MUX: would cover both ports in one chip, but 22V misses the $\geq$24V rule and it puts DSBGA-20 chip-scale back into a BOM that [escaped it](#re-select-max40203--lm66100).
- Two SS54 paralleled per port: only splits the same 3.2W between two parts and doubles the area on a board where [area is the binding constraint](../design-choices/power.md#the-constraint-that-actually-decides-it).

#### Result

D1/D2 = LM74700-Q1 + one N-channel FET each.

Pick the package at layout time. `DDF` is SOT-23-THIN-8 and `DBV` is SOT-23-6, with a different pin count, pitch and pinout (see [the second-source correction](#single-source-and-the-fallback-is-a-different-topology)).

| | SS54 (was) | LM74700-Q1 + N-FET |
| --- | --- | --- |
| Range | 40V PIV | 4-60V guaranteed (65V abs max) |
| Drop at 5A | 0.64V | ~65mV (13mΩ, provisional, FET not picked) |
| Dissipation at 5A | 3.2W | 0.33W |
| Reverse leakage | up to 50mA @100$^\circ$ C | FET Idss, uA |
| Package | SMC | SOT-23-6 or -THIN-8, leaded |
| $/tile (x2 ports) | ~\$0.10 | ~\$3.26 |

The "3.2V to 65V" figure is the front-page number. Section 6.5 guarantees `V(ANODE)` 4V min to 60V max.

65V is absolute max, and 3.2V is an automotive cold-crank ride-through figure backed by exactly one EC row (charge pump still makes $\geq$8V at 3.2V in). POR *rising* is up to 3.9V, so it won't start down there.

Quote 60V, and the low end has less room than the headline implies (see the gotchas).

It's leaded either way, so this doesn't reopen the chip-scale problem the [LM66100 swap](#re-select-max40203--lm66100) was partly done to close. It also closes the old leakage gotcha, since an off N-FET leaks microamps and "pin the SS54 part number for its reverse leakage" stops being a live item.

This is LM74700, not the `LM74800Q` listed at the [LM66100 alternatives](#accepted-risk-595v-on-a-60v-part). LM74800 adds OV/UV protection that duplicates what U11 already does, and the job here is pure reverse blocking.

#### Costs

It's ~\$3.26/tile, up from \$0.10, which sits between the discrete switches (~\$1) and the [TPS1663 eFuse i rejected at \$6](../design-choices/power.md#hv-per-side-switches-4-per-tile). On a 6-tile board that's ~\$20 of a \$250 budget.

It adds two BOM lines: the controller and an N-channel FET. There's no N-FET on this board today (AO3401A and AO4407A are both P-channel) and LM74700 drives N-channel off an internal charge pump. No new footprint though, a 30V N-FET in SOP-8 reuses the land pattern already placed 5x at Q2/Q4-Q7.

It adds ~18mm$^2$ of land across both ports vs the two SMCs, but at 0.33W instead of 3.2W it needs almost no thermal pour while the SS54s need a lot, so net area goes down.

#### Single source, and the fallback is a different topology

1,530 in stock at \$1.53 @10+, which at 2 per tile is 765 tiles. That's the third single-source part after [APH0624](#what-06mm-costs) and [the pogo connectors](../chips.md), with the same limit on build size. I'm taking it because it's the best-stocked ideal diode that clears the gates.

If 1.5k is the ceiling for the whole class, the second source has to be a different topology: a Schottky with the current capped. **!firmware-note!** The 80W firmware cap doubles as the supply-risk fallback: if LM74700 runs out, build with SS54 and a firmware cap low enough for its thermals (~2A, the 4-tile row above).

`LM74700QDBVRQ1` isn't a drop-in second source. DDF looks like a thin 6-pin variant of DBV, but it's SOT-23-THIN-8, added in datasheet Rev G (Dec 2020). From the two package drawings:

| | DBV0006A | DDF0008A |
| --- | --- | --- |
| Pins | 6 | 8 |
| Lead pitch | 0.95mm | 0.65mm |
| Land pads | 6x 1.1x 0.6 | 8x 1.05x 0.45 |
| Column spacing | 2.6mm | 2.6mm |
| Max height | 1.45mm | 1.1mm |
| MSL | 2 | 1 |
| Pinout | - | different (2x N.C, left column reversed) |

The packages differ in pitch, pad count and pinout, and only the 2.6mm column spacing is shared. So unlike APH0630/APH0624 there's no stuffing-level fallback, and the package is locked at layout.

DBV is probably the better pick despite being the older package: 0.95mm pitch is a much easier JLC assembly target than 0.65mm, and it's the longer-established part number. Check its stock separately, since the 1,530 figure was for DDF.

DDF's only advantages are 0.35mm of height and MSL-1. [z is what the case has to swallow](#revisit-height), so the height counts for something, but it's 0.35mm off a part that's already thin.

### Datasheet refs

TI ZHCSHV4G Rev G (Oct 2017, rev. Dec 2020), `Refrences/datasheets/lm74700-q1.pdf`. Rev G added the DDF package and "relaxed VCAP specs", so don't size off an older copy.

| | value | ref |
| --- | --- | --- |
| `V(ANODE)` operating | 4V min, 60V max | section 6.5 |
| Abs max ANODE-GND | +/-65V | section 6.1 |
| Abs max CATHODE to ANODE | +75V / -5V | section 6.1 |
| Abs max GATE, VCAP to ANODE | -0.3 to 15V | section 6.1 |
| POR rising / falling | $\leq$3.9V / 2.2-3.1V | section 6.5 |
| I(Q) / I(EN) / I(SHDN) | 80uA typ, 130uA max / 3uA / 0.9uA | section 6.5 |
| Charge pump band, VCAP-ANODE | hunts 12.1-13V, UVLO release 6.6V | section 6.5, 9.3.2 |
| Charge pump at V(ANODE)=3.2V | $\geq$8V | section 6.5 |
| `V(AK REG)` regulation point | 20mV (13-29) | section 6.5 |
| Full-conduction threshold | 50mV (34-57) | section 6.5 |
| Reverse blocking threshold | -11mV typ, -2mV worst | section 6.5 |
| Reverse turn-off delay | 0.45us typ, 0.75us max | section 6.6 |
| Gate drive source / sink | 11mA / 2.37A | section 6.5 |
| `T(DRV_EN)` = 75us + C(VCAP)·6.6V/300uA | ~2.3ms at 0.1uF | section 9.3.2 Eq.1 |

R$\theta$JA is 189.8$^\circ$ C/W (DBV) / 133.8$^\circ$ C/W (DDF) per section 6.4 and doesn't matter, the controller burns 130uA * 20V ~2.6mW. All the heat is in the FET.

ORing is a supported configuration. Section 10.2 and Fig. 10-18 show exactly this topology: two controllers, two N-FETs, cathodes tied to a common output, with measured switchover waveforms at 12V vs 15V (Fig. 10-12 to 10-17). See the gotchas for what it doesn't cover.

### Result / parts (to draw)

Per channel, x2:

| pin | net | note |
| --- | --- | --- |
| ANODE | `VBUS1` / `VBUS2` | FET source. Also the supply pin |
| CATHODE | `VBUS` | FET drain |
| GATE | FET gate | short, fat trace, section 12.1 |
| VCAP | C to ANODE, 0.1uF | section 10.1.1.2.3. To ANODE, not GND (see gotchas) |
| EN | ANODE | Table 5-1 always-ON. No divider, no pull-up in any app circuit |
| GND | GND | |
| N.C (DDF only) | - | pins 3 and 7 |

| passive | value | ref |
| --- | --- | --- |
| C(VCAP), VCAP->ANODE | 0.1uF, and $\geq$10x C(ISS) of the FET | section 10.1.1.2.3, 6.3 |
| C(IN), ANODE->GND | 22nF min. Section 11 wants more when the supply is far away (a USB-C cable is metres, so go bigger) | section 6.3, 11 |
| C(OUT) | 100nF min, already covered by PD+ bulk on the shared node | section 10.1.1.2.3 |
| gate resistor | none. Section 12.1 actively discourages added gate impedance | section 12.1 |

That's three passives and a FET per channel, with no soft-start network (the datasheet doesn't specify one).

#### Picking the N-FET: three gates

The datasheet gives three requirements for the FET:

1. Vgs rating $\geq$15V. Section 6.3 has an explicit Recommended Operating Conditions row for it, because the charge pump drives 12-13V regardless of input. This is the binding one and it kills a lot of small logic-level N-FETs. The alternative is a gate zener (section 10.1.1.2.2), the same crutch [the AO3401A positions](#hv-per-side-switches-picking-the-fet) got criticised for needing.
2. Vth(max) $\leq$2.5V (section 10.1.1.2.2). It's a loop-stability requirement: in regulated conduction the part servos Vgs to hold 20mV across the FET, and a high-Vth FET forces that loop to run where gm is poor.
3. `20mV / I(nom) $\leq$ Rds(on) $\leq$50mV / I(nom)` (section 10.1.1.2.2). A lower Rds(on) is not better: a higher value gives the reverse comparator more voltage to read at low reverse current.

The third gate conflicts with the 5A bound. Sized against the 5A hardware bound the window is 4-10mΩ (0.1-0.25W at 5A). Sized against ~1.4A nominal (the 4-tile row) it's 14-36mΩ (0.35-0.9W at 5A).

No single value covers both. Sized to the bound, the reverse comparator sees ~11mV at nominal load, so with the -2mV worst-case threshold the trip point wanders over a wide band of reverse current. Sized to nominal, a few hundred mW is spent at a 5A ceiling that firmware is capping anyway.

I'm sizing to nominal because the 5A case is brief and runs cool enough in SOP-8, while reverse detection is active whenever the part is powered. Target the mid-teens in mΩ.

#### Candidates

Gated on Vgs, Vth(max) and Rds(on), only two N-channel SOP-8 parts at $\geq$30V on LCSC are left. Figures are from the datasheets in `Refrences/datasheets/`, not LCSC's description field, which carries the *typical* Vth (AP3010 reads 1.6V there and is 3.0V max, so it fails the 2.5V gate).

- NCE4009S (C189610): 40V, Vth max 2.0V, Rds@10V 12.9 typ / 16mΩ max, 9A (6.4A @Tc=100$^\circ$ C), 10.9k in stock, \$0.141.
- AO4406A (C2944312): 30V, Vth max 2.5V, Rds@10V 10 typ / 13mΩ max, 12A (8A @70$^\circ$ C), 53.9k in stock, \$0.104.

Everything in the 15-25mΩ sweet spot is a dual or an N+P pair, so the singles cluster at 8-13mΩ.

WSP4882 (C377862, dual-N, 20mΩ) came closest and has the best gate overdrive, but its pinout is incompatible:

| | pinout |
| --- | --- |
| WSP4882 | `1=S1, 2=G1, 3=S2, 4=G2, 5/6=D2, 7/8=D1` |
| the single | `1,2,3=S / 4=G / 5-8=D` |

Committing to it would turn the other two from stuffing-change fallbacks into a respin.

The conducting half also gets 1 source and 2 drain pins instead of 3 and 4, which is why it's rated 8A where AO4406A is 12A in the same package.

#### The handoff window

Loop instability could put noise on VBUS, which is U11's input. At steady state it can't matter: post-PD, U11A holds until VBUS falls below 5.640V, which at 20V operation is a 14V excursion.

The window that matters is the handoff itself. VBUS is ~5.7V and the load is MCU + comms only, roughly 150mA. Holding the 20mV regulation point at 150mA needs ~133mΩ of effective Rds, so the loop has to back the FET off a long way:

| | Rds typ | ratio to 133mΩ | overdrive | Vgs sits at | worst-case Vth part |
| --- | --- | :---: | --- | --- | --- |
| AO4406A | 10mΩ | 13x | 0.86V | ~2.4V | below its own 2.5V Vth max |
| NCE4009S | 12.9mΩ | 10x | 1.15V | ~2.7V | 0.7V of overdrive left |
| WSP4882 | 20mΩ | 6.7x | 1.7V | ~3.5V | 1.5V |

NCE4009S wins because its Vth ceiling is 0.5V lower and its Rds is 29% higher, which both raise the overdrive at the light-load handoff point.

If the loop hunts, it can only swing between 0mV (reverse trip) and 50mV (full conduction), so the worst case is ~50mV of jitter on VBUS, which can't cause chatter against U11A's 132mV hysteresis band.

#### Result

D1/D2 FET = NCE4009S (C189610), ~\$0.141, SOP-8.

Fallback = AO4406A (C2944312). Same pinout (`1,2,3=S / 4=G / 5-8=D`), so it's a stuffing change. It trades the overdrive margin back for better thermals (R$\theta$JA 50 vs 62.5$^\circ$ C/W, PD 4.5 vs 2W), 5x the stock and 4 cents. Take it if the bench says the light-load loop is clean.

Both are Extended, so it's one setup fee either way, and neither needs a new footprint: `Package_SO:SOP-8_3.76x4.96mm_P1.27mm` is already placed 5x at Q2/Q4-Q7.

Thermals at the 5A bound: 16mΩ max * 25A$^2$ = 0.4W * 62.5$^\circ$ C/W = 25$^\circ$ C rise. The 40V rating is double the 20V rail; the rest of the board uses 30V parts.

### To do
- [x] Commit to DBV or DDF: **DDF** (`LM74700QDDF`, C3236229, SOT-23-8), that's what's on the board and in the ordered BOM
- [x] D1/D2 = LM74700-Q1 (replaces SS54), now U17/U18 in the schematic with Value and LCSC set
- [x] N-FET: NCE4009S (C189610), Q13/Q14, SOP-8
- [x] LCSC set on both new parts (C3236229, C189610)
- [ ] `VBUS*` needs a netclass. It's on `Default`, so it's invisible to *every* custom rule in `Voided-Oblivion.kicad_dru`, including `sensor lines away from the power rails`
- [ ] [layout-checklist](../layout-checklist.md) needs a Kelvin-sense entry for ANODE/CATHODE (see gotchas)
- [ ] Bench-test both ports at the same voltage (both 5V, then both 20V), see gotchas
- [x] [chips](../chips.md): SS54 line replaced
- [x] [power design-choice](../design-choices/power.md#the-anti-freetime-list-parts--details): "backfeed/OR'ing protection on each PD input" closed

### Notes / gotchas
- The datasheet doesn't flag the FET's body-diode orientation. Correct is ANODE->source, CATHODE->drain (Table 5-1). With source and drain swapped the body diode conducts reverse current freely, so annotate it on the schematic and check the netlist.
- A floating EN is safe: the internal 3uA sink disables the part and reverse blocking still works (section 9.3.4/9.4.1), but forward current then goes through the body diode, ~3W of drop at 5A.
- C(VCAP) references ANODE (section 10.1.1.2.3). VCAP-to-ANODE abs max is 15V (section 6.1), so a GND-referenced cap blows through it the moment PD negotiates past 15V.
- Kelvin-sense ANODE and CATHODE to the FET pads (section 12.1). At 5A, 4mΩ of shared trace is 20mV, a full regulation setpoint.
- `VBUS` is electrically continuous with PD+ through Q2's 13mΩ, with ~0.87A RMS input ripple at 400kHz from U6 alone at 2A/20V. Treat it as PD+ for keepout purposes.
- With both ports plugged in at once, only one controller conducts but both need the full 5A rating. TI measures this at 12V vs 15V (section 10.2, Fig. 10-12 to 10-17). The equal-voltage case isn't characterised: both controllers may sit in regulated conduction at once, sharing in an undefined ratio.
- There's no internal short-circuit protection, and section 11 makes the upstream supply responsible. The USB-C source's own OCP covers that here.
- Live-connector insertion isn't validated by the datasheet, which only covers automotive pulses (section 10.1.1.3).
- CATHODE-to-ANODE is rated +75V but only -5V, so hot-plugging 20V onto a discharged `VBUS` puts ANODE ~20V above CATHODE. The FET body diode clamps it at ~0.7V in practice.
- All inrush goes through that diode for `T(DRV_EN)` (~2.3ms at 0.1uF, section 9.3.2 Eq.1), so check the chosen FET's repetitive pulsed body-diode rating against worst-case inrush into the shared node.
- The 4V floor leaves little room. vSafe5V is spec'd down to 4.5V at the port, and IR drop through the cable, connector and FET at 5A eats into that, so check the VBUS budget at the pin.
- `Refrences/datasheets/SS54-schottky.pdf` is actually the 1N5817-1N5819 (1A axial) datasheet. A correct one was fetched as `ss54-schottky-actual-mdd.pdf`.

## Bulk caps and the footprint defect

Fix before ordering. Four capacitors have values that don't exist in the footprint they were given, and two more (C26, C31) can't be bought at the voltage their net sees.

| Ref | Value | Footprint | Net | Problem |
| --- | --- | --- | --- | --- |
| C28, C29 | 22uF | 0402 | +5VA | 22uF doesn't exist in 0402 |
| C34, C35 | 22uF | 0402 | +5VP | 22uF doesn't exist in 0402 |
| ~~C41~~ | ~~100uF~~ 1uF | 0402 | ~~BS+~~ +5VA | resolved, repurposed as U9's input cap |
| C26, C31 | 10uF | 0402 | PD+ (to 20V) | 10uF in 0402 is only made at $\leq$6.3V |
| C24 | ~~10uF~~ 1uF | 0402 | BS+ (~5.7V) | fine: 1uF 0402 at 16V+ is easy. The 10uF concern was a doc error |
| C40 | 10uF | 0402 | +3V3 | 6.3V part is OK here |

C26 and C31 are the serious pair, sitting directly on a 20V rail. The "cap voltage-derating pass" open in the [build log](../build-log.md) assumed the parts exist and only lose capacitance under bias, which understates this.

What it needs:
- PD+ rail (C25, C26, C31, C32): 25V minimum, 50V preferred. At 20V bias a 25V X7R is at 80% of its rating, where capacitance falls steeply, while a 50V part at 40% loses little. 0805 or 1206. The 0.1uF HF parts can stay 0402 if they're rated right.
- Buck outputs (C28/C29, C34/C35): 44uF total each (TI's Table 7-2 value). Do it as 2x22uF in 0805/1206 at 16-25V, and check the actual part's DC-bias curve (you can easily lose half the nominal at 5V bias in a small case).
- ~~**C41 100uF on BS+:** needs 1206 minimum, or a polymer/tantalum.~~ Resolved, C41 is 1uF on +5VA. The defect list is now 4 parts, all 22uF (C28/C29/C34/C35).
- ~~**C24 10uF on BS+:** 0603/0805 at 16V.~~ C24 is 1uF as built.

Everything at 100nF and below is fine in 0402 as long as the parts on PD+ are rated $\geq$25V.

Back to [schematic-design index](index.md) · [checklist](../schematic-checklist.md) · [research](../research/README.md)
