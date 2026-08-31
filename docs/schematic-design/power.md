# Power: schematic-design calcs

Datasheet math and part picks for the power block.

- Parts: [chips](../chips.md)
- Wiring and behavior: [power design-choice](../design-choices/power.md)
- The story of drawing the front end (implement, snags, re-select): [implementation](implementation.md)

Rails: PD+ (HV, 5.7-20V), BS+ (bootstrap 5V, always on), +5VA (clean buck out), +5VP (gated buck out, RGB/submodules), +3V3 (clean), GND.

Values here are what's in the schematic, with the math behind them. Where the independent [datasheet research](../research/README.md) proposed something different, both are shown and the disagreement is resolved explicitly.

Sometimes the research is right and it's a to-do, sometimes the board is right because the research only saw one chip and not the whole system. Those are the interesting rows.

Per-section skeleton: Goal -> Datasheet refs -> Math -> Result -> Notes/gotchas.

## Contents
- [Clean buck: TPS54302 (U5)](#clean-buck-tps54302-u5)
- [Big buck: TPS54302 (U6)](#big-buck-tps54302-u6)
- [Picking the inductors (L2/L3)](#picking-the-inductors-l2l3)
- [3V3 LDO: XC6220B331MR (U7)](#3v3-ldo-tlv76733drvr-u7)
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

5.0V from PD+, ~150-300mA. Feeds the 3V3 LDO (through BS+) and gets OR'd onto BS+ by the ideal diode.

### Datasheet refs
- TI SLVSDG6C. Vref 0.596V ($\pm$2.5%, 0.581-0.611), section 5.5.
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

R18 contributes 0.05% to the ratio. It just isolates the FB tap from the output node. Keep it, but the divider equation is effectively R19/R20.

The research proposed 110k/15k -> 4.967V (-0.67%), which is tighter. Not worth changing: re-spinning two resistors buys nothing.

### Math: inductor (L2 = 10$\mu$H)
Ripple $\Delta I$ at $V_{\text{in}} = 20\,\text{V}$, with $L = 10\,\mu\text{H}$ and $f_{\text{sw}} = 400\,\text{kHz}$:

$$
\Delta I = \frac{V_{\text{out}}(V_{\text{in}} - V_{\text{out}})}{V_{\text{in}} \cdot L \cdot f_{\text{sw}}}
= \frac{5(20-5)}{20 \cdot 10\mu \cdot 400\text{k}} = 0.938\,\text{A p-p}
$$

Below half that ripple the converter is in DCM:

$$
I_{\text{load}} < \frac{\Delta I}{2} = 0.469\,\text{A}
$$

Load is 150-300mA, so this buck is in DCM / pulse-skip across its entire operating range, not fixed-frequency CCM. Peak inductor current stays under ~0.77A, so nothing is stressed.

The research derived 100$\mu$H to get 30% ripple in CCM at 300mA, and it's right that 10$\mu$H is nowhere near that. But DCM on a 300mA rail behind 44$\mu$F and an LDO is fine, and 100$\mu$H in a package that fits is a much worse part.

So 10$\mu$H stays, but see the gotchas below, because it does have a consequence.

### Result / parts (as-built)
| Ref | Value | Role |
| --- | --- | --- |
| R19 / R20 | 100kΩ / 13.3kΩ | FB divider -> 5.08V |
| R18 | 49.9Ω | FB sense isolation |
| C30 | 75pF | feedforward across R19 (TI ref-design value) |
| L2 | 10$\mu$H | DCM at this load |
| C28, C29 | 22$\mu$F * 2 = **44$\mu$F** | Cout, matches TI Table 7-2 exactly |
| C26 / C25 | 10$\mu$F / 0.1$\mu$F | Cin bulk / HF |
| C27 | 0.1$\mu$F | CBOOT |
| R34 | 100kΩ | pull-up to +3V3 for the U11B open-collector EN |

### Notes / gotchas
- EN comes from U11B, not a divider. `+5VA EN` is U11B's open-collector output, pulled to +3V3 by R34, and it's high (enabled) above the trip.
    - EN sees 3.3V, inside the 5.5V recommended max and well under the 7V abs max.
    - This is the [enable-from-trigger trick](implementation.md#the-enable-from-trigger-thing-the-good-bit). It's better than the research's suggested VIN divider, because it enables off the *same comparison* that connects PD+ rather than off the rail being started.
- The buck is enabled at ~5.95V but can't actually regulate 5V until ~7-9V in. Between those it sits in dropout, output ~ VIN - (RDS(on) * I) ~ 5.8V.
    - That's harmless (BS+ just sits a bit low, the LDO still has >2V of headroom) and it only lasts as long as the PD ramp, which is milliseconds. It's a real operating state, not an error.

> ⚠ **Both bullets above superseded (2026-08-20).** The "~7-9V" regulation floor is wrong. The part is designed for 100% duty (section 6.3.10) and holds 5.08V from **~5.13V in** at this rail's load.
>
> And the enable-from-trigger arrangement turned out to be the load-bearing half of the fifth cold-start latch.
>
> Both are replaced by [the revisit below](#revisit-2026-08-20-the-first-handoff-kills-bs-and-the-fix-is-moving-vin-to-vbus).
- The rail called "clean" is the one running DCM. Variable-frequency pulse-skip ripple -> MAX40203 -> BS+ -> LDO -> 3V3 -> hall sensors and the ADC.
    - The LDO's PSRR is a single 50dB @ 1kHz point and it has no output-noise spec at all (see the LDO section), so the ADC noise path isn't characterised end-to-end anywhere.
    - Not a blocker, but if key readings turn out noisy, this chain is the first suspect, and the fix is more Cout or a bigger L, not a different sensor.

> **Superseded.** This rests on the LDO having no noise spec. That's true of the XC6220, but [the as-built part is a TLV76733](#revisit-the-part-is-a-tlv76733-not-an-xc6220-and-it-changes-three-conclusions), which publishes **60 $\mu$VRMS** output noise and **70 dB @ 1 kHz / 46 dB @ 1 MHz** PSRR.
>
> That is 0.07 LSB. The chain *is* characterised, and only ADC_AVDD (review F6) is still open.

- No PG pin, so "did the big buck come up" has to be inferred some other way if that ever matters.

### Revisit (2026-08-20): the first handoff kills BS+, and the fix is moving VIN to VBUS

A blind review round (KiCad files + datasheets + a one-page requirements brief, no docs, no prior reviews) found the fifth cold-start latch, and it's the big one: **the handoff itself**.

Four sighted review passes missed it, and the reason they missed it is on this page.

At the trip Q1 opens and BS+'s only remaining source is +5VA. At the *first* handoff +5VA doesn't exist.

U5's VIN is PD+, which only comes alive through Q2's ~1-3ms gate soft-start, and then the TPS54302 runs its **fixed 5ms internal soft-start** (section 6.3.9, no pin, not adjustable).

That's a $\geq$**6ms gap**. Against it:

| Rail | Holdup | From |
| --- | --- | --- |
| BS+ | ~15$\mu$s | C24+C76 = 2$\mu$F, down to LDO dropout at ~0.3A |
| +3V3 | ~50$\mu$s | ~25$\mu$F |
| total | **~65$\mu$s** | against $\geq$6ms |

The MCU and both PD PHYs brown out mid-negotiation, at any source slew rate.

Then it latches. R34 pulls `+5VA EN` up to +3V3, the rail that just died.

The EN pin's own pull-up is 0.7-1.55$\mu$A, which against 100k into a discharged rail parks EN at ~0.15V vs the 1.23V threshold. The buck can never start, even with PD+ sitting at 9-20V.

Recovery is the source hard-resetting back to vSafe5V, where Q1 recloses and the whole thing loops.

As built, this is a **5V-only keyboard**: PD+, +5VP, RGB and edge HV export are all unreachable.

Every review missed it because this page told them it was fine.

The [handoff dip bullet](#ideal-diode-lm66100-u9) computes 3.1$\mu$s assuming +5VA is already at 5.08V. That's true for a steady-state renegotiation dipping back through the trip, and never true at the first handoff, which is the only one that matters.

The scope note at the bottom of this page even says U5's soft-start and inrush "land right in the window where U11A is deciding". i was staring at the collision and filed it as an oscillation question instead of a sequencing one.

Every sighted review inherited the 3.1$\mu$s number and checked the EN network statically.

The blind reviewer had no number to inherit, so it walked the bring-up order. That's the lesson this project has now written down **three** times.

The fix: U5's VIN moves from PD+ to VBUS, and the buck becomes always-on.

- VBUS never disappears during a negotiation, it just changes value, and the TPS54302 rides 4.5-28V.
    - With the buck already running when Q1 opens, U9 catches BS+ within $\mu$s and there is no gap at all. No brownout, no reboot, no latch.
    - The 3.1$\mu$s dip analysis becomes *true as written* in this topology.
- EN floats (internal pull-up = default-on, the datasheet's own always-on config). R34 is deleted and U11B's output is disconnected (inputs stay biased, output NC).
    - The [enable-from-trigger trick](implementation.md#the-enable-from-trigger-thing-the-good-bit) is superseded.
    - Its stated reason ("don't enable off the rail being started") confused the buck's *input* with its *output*. An EN referenced to VIN was never a chicken-and-egg, since PD+ isn't something the clean buck produces.
- Cin: C26 10$\mu$F -> 2x 4.7$\mu$F (`CL31B475KBHNNNE`, **C51205**, same CL31B 50V X7R family as the new 10$\mu$Fs).
    - The input caps move to VBUS with the pin, and VBUS is the rail with the 10$\mu$F attach ceiling.
    - 2x 4.7 + C25's 0.1 + the ~0.3 already there = **9.8$\mu$F, under the ceiling**, where a single 10$\mu$F would land at 10.4.
    - At 20V bias the pair is ~6-7$\mu$F effective, a little under TI's ">10$\mu$F". That's accepted, because input ripple current is smallest exactly where the derating is worst (at 5V in, duty is ~100% and input current is nearly DC, and at 20V the duty is short).
- Pre-PD the buck idles in dropout at ~VIN behind U9 while Q1 carries the load. The OR just works, with sub-mA of overhead against the 500mA budget.
- Known costs: possibly a whisper of Eco-mode coil whine in the seconds before negotiation (molded inductor, unlikely audible), and the input hot loop now lives on a port-facing net, so route it tight when the corner gets re-done.

Alternatives rejected:
- Re-referencing R34 to a VBUS divider kills the latch but keeps the reboot.
    - The FUSB302s are on 3V3 too, so they lose their AUTO_CRC config mid-brownout, and contract completion becomes a race against the source's PS_RDY timing.
    - It's patchable with a PHY keep-alive island (schottky + ~47$\mu$F), but that's managing the failure instead of removing it.
- A dedicated bridging regulator for BS+ also removes it, but adds a part the moved buck provides for free.

Status: **decided, not yet applied in KiCad.**

Schematic: U5 VIN + C25/C26 re-netted to VBUS, R34 deleted, U11B output NC'd, C26 revalued, one new 4.7$\mu$F placed.

PCB: re-route the input corner from the PD+ pour to VBUS copper.

Erratum, and it's probably how VIN ended up on PD+ in the first place. Session 2 logged *"TPS54302 can't make 5V below ~9V in"* and this page repeated it as "~7-9V". Both wrong.

The part does 100% duty in dropout: full 5.08V regulation from **~5.13V in at 0.3A** (dropout = I x (85m$\Omega$ HS FET + 68m$\Omega$ DCR)), ~5.3V at 1.3A, ~5.5V at 2.6A.

The 9V figure was only ever true as a *PD-menu* fact (nothing is offered between 5V and 9V), not a silicon fact.

If you believe the buck is useless at 5V, there's no reason to feed it VBUS. Kill the belief and the better topology falls out.

## Big buck: TPS54302 (U6)

5.0V gated, for RGB + submodule ports, ~2A worst case.

### Math
Same divider (R25 100kΩ / R26 13.3kΩ, R24 49.9Ω) -> 5.080V, and the same 10$\mu$H. Ripple at $V_{\text{in}} = 20\,\text{V}$ is $\Delta I = 0.938\,\text{A}$ p-p.

Load is 2A, far over half the ripple, so this one runs in CCM across the whole range:

$$
I_{\text{load}} = 2\,\text{A} \gg \frac{\Delta I}{2} = 0.469\,\text{A}
$$

Peak is $2 + 0.469 = 2.47\,\text{A}$, and:

$$
I_{L(\text{rms})} = \sqrt{2^2 + \frac{0.938^2}{12}} = 2.02\,\text{A}
$$

The inductor needs Isat $\geq$3A and Irms $\geq$2.5A. The research derived 15$\mu$H / 2.39A peak, and 10$\mu$H gives 2.47A peak, so the same class of part. 10$\mu$H is fine here.

Conduction loss at VIN=9V, D=0.556, off the 25$^\circ$ C RDS(on) figures, the only tabulated case:

$$
P_{\text{HS}} = 2.02^2 \cdot 0.085 \cdot 0.556 = 0.193\,\text{W}
$$

$$
P_{\text{LS}} = 2.02^2 \cdot 0.040 \cdot 0.444 = 0.072\,\text{W}
$$

So a conduction floor of ~0.27W. Switching loss isn't published in this datasheet, so i doubled it as a rough allowance:

| | |
| --- | --- |
| switching allowance | ~0.5W |
| R$\theta$JA | 118.9$^\circ$ C/W |
| $\Delta$TJ | ~60$^\circ$ C |

Fine at 25$^\circ$ C ambient, tight in a closed tile at 45$^\circ$ C+. Copper pour is the whole thermal story on this package.

### Notes / gotchas
- EN is GPIO14 push-pull with R38 100kΩ pulling down, so it defaults off.
    - The research warned against push-pull EN, but that applies when a VIN-referenced UVLO divider is present and would be fought. There isn't one here, and a GPIO trivially overrides the 0.7$\mu$A internal pull-up, so push-pull is fine as drawn.
- **!firmware-note!** The big buck has no input UVLO at all. If firmware asserts GPIO14 while PD+ is still ~5.7V, the buck runs in dropout into the LED chain.
    - Nothing breaks, but it's a firmware sequencing responsibility: don't enable +5VP until PD reports $\geq$9V.
- Overcurrent is hiccup, not a trip. Cycle-by-cycle limiting first, then after tHIC_WAIT = 512 cycles (1.28ms at 400kHz) it shuts down and retries after 16384 cycles (41ms).
    - A shorted submodule port therefore draws elevated current for ~1.3ms every ~41ms indefinitely. Relevant to whatever the firmware power budget thinks is happening.
- Inductor Isat 3A is chosen against the 2.47A *operating* peak, not the IC's 6A max current limit, so a hard output short saturates the inductor before the IC's limit trips. Normal trade-off, noted for the record.
    - The part actually chosen is 4.57A worst case / 5.5A typ, which narrows this a lot without closing it, see [picking the inductors](#picking-the-inductors-l2l3).

## Picking the inductors (L2/L3)

L2 and L3 have been 10$\mu$H with no footprint and no part number since I drew them, which makes them the only thing on the board that hard-blocks a fab order. Everything else is at worst a respin risk, this is a "can't generate a BOM" problem.

### Identify
Both are 10$\mu$H, already settled in the [big buck](#big-buck-tps54302-u6) section. The research wanted 100$\mu$H on the clean buck and 15$\mu$H on the big one, and the answer was that DCM on a 300mA rail behind 44$\mu$F and an LDO is fine. So this is a part pick, not a value decision.

| | L2 (clean buck U5) | L3 (big buck U6) |
| --- | --- | --- |
| Load | 150-300mA | up to 2A |
| Mode | DCM across the whole range | CCM |
| Peak current | ~0.77A | 2.47A |
| Irms | ~0.3A | 2.02A |
| Minimum spec | Isat $\geq$1A | Isat $\geq$3A, Irms $\geq$2.5A |

L3 is the one with a real spec. L2 could be almost anything.

The spec i care about most is DCR, specifically DCR x 2.02$^2$ at worst case.

The TPS54302 has no exposed pad ([R$\theta$JA is 118.9$^\circ$ C/W and copper pour is the entire thermal story](#big-buck-tps54302-u6)) and the inductor sits on that same pour. So its I$^2$R is a second heat source next to a part already at $\Delta$TJ ~60$^\circ$ C at full load.

2A is a worst case though, not the operating point. The RGB chain at the datasheet-recommended brightness ceiling is ~500mA and the rest is submodule ports.

At 500mA the difference between a 30mΩ part and a 105mΩ part is 19mW and nobody cares. DCR only earns its weight in the corner case: a fully-loaded tile in a closed case at 45$^\circ$ C ambient, which is the condition this board is least characterised for.

Gates (anything that fails these is out before scoring):
- 10$\mu$H $\pm$20%
- Isat $\geq$3A, Irms $\geq$2.5A (L3)
- in stock at LCSC in real quantity (this goes to JLC assembled, so orderable means orderable there)
- shielded (it sits next to 30 analog hall sensors feeding a 12-bit ADC)

34 parts in the JLC catalogue clear those gates at 10$\mu$H. Most are eliminated on size alone, since the low-DCR end of the market is 13x12mm parts meant for 10A rails.

### Brainstorm
All Isat/Irms figures below are from the manufacturer datasheets, not LCSC's description field. That field lists two unlabeled current numbers in inconsistent order, which is a great way to design in a part with half the saturation current you thought.

| | part | LCSC | land | H | DCR max | Irms | Isat | stock | \$ @vol |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A | APH0630T100M (APV) | C5349698 | 7.0x6.6 | 2.8 | 68mΩ | 3.91A | 4.57A | 59.2k | \$0.052 |
| B | PSPMAA0603-100M-ANF | C436542 | 7.1x6.6 | 3.0 | 105mΩ | 3.0A * | 7.0A * | 38.8k | \$0.071 |
| C | PSPMAA0805-100M-ANP | C2962885 | 8.5x8.0 | 5.0 | 35mΩ | 6.0A * | 10.0A * | 7.6k | \$0.199 |
| D | APH1040T100M (APV) | C5349715 | 11x10 | 3.8 | 30mΩ | 7.8A | 8.5A | 9.5k | \$0.135 |
| E | XGL6060-103MEC (Coilcraft) | C3911721 | 6.7x6.5 | 6.1 | 20.4mΩ | 7.3A | 10.0A | 716 | \$2.88 |

\* typical only. APV publishes worst case *and* typical for both currents, PROD Tech only typical.

A and D are quoted at worst case, so B and C are flattered by about the same margin APV's own spread shows (~20%). B's headline 7.0A Isat isn't the same kind of number as A's 4.57A, and i'd rather compare honestly than let the part with the vaguer datasheet win a row.

What each costs at Irms = 2.02A, and the resulting temperature rise (both makers define Irms as the current giving a 40$^\circ$ C rise, so this scales as I$^2$):

| | I$^2$R @ 2.02A | temp rise | Isat vs the 2.47A peak | Isat vs the IC's 6A limit |
| --- | --- | --- | --- | --- |
| A | 0.28W | 11$^\circ$ C | 1.85x | 4.57A, saturates first |
| B | 0.43W | 18$^\circ$ C | 2.8x * | 7.0A *, IC trips first |
| C | 0.14W | 4.5$^\circ$ C | 4.0x * | 10A * |
| D | 0.12W | 2.7$^\circ$ C | 3.4x | 8.5A |
| E | 0.08W | 3.1$^\circ$ C | 4.0x | 10A |

Two things i didn't expect fell out of that table:

- Below 8.5x8mm there's basically no low-DCR part. The whole 7x6.6 class sits at 60-105mΩ. The one exception is the Coilcraft (20.4mΩ in 6.7x6.5), which costs 30x more and there are 716 of them.
- Height matters, and i nearly missed it. The PROD Tech series has one land pattern in six heights (6.6x7.1mm at 1.8/2.0/2.4/3.0/4.0/5.0mm).
    - Low profile is only a *nice to have* in [form factor](../design-choices/form-factor.md), but taking 5mm instead of 3mm for a part going on a keyboard is a choice to make on purpose rather than by not looking.

### Select

| Criteria | Weight | A | B | C | D | E |
| --- | :---: | :---: | :---: | :---: | :---: | :---: |
| Worst-case loss / heat on a shared pour | 9 | 6 | 3 | 9 | 9 | 10 |
| Sourcing (stock at LCSC) | 7 | 10 | 9 | 7 | 7 | 3 |
| Board area | 6 | 9 | 9 | 6 | 3 | 10 |
| Height | 6 | 9 | 9 | 4 | 6 | 2 |
| Isat headroom | 5 | 5 | 8 | 10 | 9 | 10 |
| Cost | 5 | 10 | 9 | 6 | 7 | 1 |
| Footprint already in KiCad | 3 | 10 | 3 | 3 | 10 | 10 |
| **Weighted Total** | | **337** | 292 | 279 | 294 | 268 |

A: APH0630T100M (C5349698), 337/410 = 82%.

It's not close, and it isn't a compromise on anything except saturation current. Against B, the best-stocked cheap one:

| | A | B |
| --- | --- | --- |
| DCR | 68mΩ | 105mΩ |
| Irms | 3.91A | 3.0A |
| LCSC stock | 59k | 39k |
| \$ @vol | \$0.052 | \$0.071 |

A also has a stock KiCad footprint. That combination is unusual enough that i went back and re-read both datasheets to check i hadn't crossed a column. i hadn't.

I figured I'd pay a bit more for a low-DCR part, and had picked out the 8.5x8x5.0mm 35mΩ one (C) before doing the table. It loses on height: 5mm of z on a low-profile board to save 0.14W in a condition that rarely happens.

The DCR row is genuinely weighted 9 and C genuinely wins it, it just isn't enough. The right part was the one that was better on six rows out of seven, and i'd have missed it shopping on one axis.

#### The downside of A
Isat is 4.57A worst case (5.5A typ), under the TPS54302's 6A current limit. On a hard output short the inductor saturates before the IC's protection trips.

B's 7.0A wouldn't, though see the asterisk above about what kind of number that is.

I'm taking it anyway. The big buck gotcha was written assuming a 3A Isat part, so this is a large improvement on what was already documented and accepted, not a new hole.

Against the 2.47A operating peak A has 1.85x of margin. A short is survivable anyway: the IC hiccups (1.3ms on, 41ms off, indefinitely), and inductance dropping 30% past saturation only makes the current ramp faster inside that 1.3ms window. Nothing is destroyed.

What goes into the schematic is the land pattern, not the part. APV's datasheet shows APH0615 / 0618 / 0620 / 0624 / 0630 / 0640 / 0650 all on the *same* 2.35x 3.50mm pads, seven heights from 1.3 to 4.8mm on one footprint.

LCSC stocks three at 10$\mu$H:

| part | LCSC | H | DCR max | Irms | Isat | stock |
| --- | --- | --- | --- | --- | --- | --- |
| APH0624T100M | C19634013 | 2.2mm | 101mΩ | 2.51A | 3.32A | 1.5k |
| APH0630T100M | C5349698 | 2.8mm | 68mΩ | 3.91A | 4.57A | 59.2k |
| APH0650T100M | C5349687 | 4.8mm | 60mΩ | ~4.5A | ~5.3A | 0.8k |

So if the saturation trade ever looks wrong, or a batch goes out of stock, it's a stuffing change, not a respin. That needs 4.8mm of z-clearance over the footprint, which costs nothing now and can't be added later.

### the L2 question: one part or two?
L2 needs Isat $\geq$1A against a 0.77A peak, so almost anything works. Two ways to go:

| | separate part | reuse the L3 part |
| --- | --- | --- |
| L2 part | SWPA4030S100MT (C38117), 4x4x3.0mm | APH0630T100M (C5349698) |
| DCR | 130mΩ -> 12mW at 300mA | 68mΩ -> 6mW |
| Isat margin | 2.4A = 3.1x | 4.57A = 5.9x |
| Area | 16mm$^2$ | 47mm$^2$ (+31mm$^2$) |
| Height | 3.0mm | 2.8mm, shorter |
| Unit price | \$0.063 | \$0.052 |
| BOM lines | 2 (two setup fees) | 1 |
| KiCad footprint | `L_Sunlord_SWPA4030S` | `L_APV_APH0630` |

L2 reuses the L3 part. The big inductor is cheaper per unit than the small one, has lower DCR and is the same height.

Sharing it means one BOM line and one JLC setup fee. The whole cost is 31mm$^2$ of board area, about 0.3% of a tile. That's not a close call.

If placement gets tight, L2 can drop to the SWPA4030S. It's a different footprint, so that's a layout change, not a stuffing change: decide before routing.

### Revisit: height

Nothing about the analysis above is wrong, but one weight was.

Height was scored at 6 because [form factor](../design-choices/form-factor.md) calls low profile a *nice to have*. It isn't: on a keyboard z is the dimension the case has to swallow, and there is no version of this where 2.8mm and 1.8mm are the same to me.

**Height goes to 9. Board area drops 6 -> 3**, because area turned out to be the thing i had backwards.

I argued the inductor was too wide to fit, and that was nonsense. The claim was that nothing over ~5.07mm fits outside a switch body, which is true and irrelevant. U1 is a 10x10 QFN that overlaps switch bodies by 39.1mm$^2$, 32% of its own courtyard, and everything on this board sits partly under a switch. That's the design.

Area is a budget here, not a wall, and i'd promoted it to a wall.

So: same five candidates, same scores, two weights moved.

| Criteria | Weight | A `0630` | B | C | D | E |
| --- | :---: | :---: | :---: | :---: | :---: | :---: |
| Worst-case loss / heat on a shared pour | 9 | 6 | 3 | 9 | 9 | 10 |
| Height | 9 | 9 | 9 | 4 | 6 | 2 |
| Sourcing (stock at LCSC) | 7 | 10 | 9 | 7 | 7 | 3 |
| Isat headroom | 5 | 5 | 8 | 10 | 9 | 10 |
| Cost | 5 | 10 | 9 | 6 | 7 | 1 |
| Board area | 3 | 9 | 9 | 6 | 3 | 10 |
| Footprint already in KiCad | 3 | 10 | 3 | 3 | 10 | 10 |
| **Weighted Total** | | **337** | 292 | 273 | 303 | 244 |

A still wins, 337/410 = 82%, the identical total it scored before. That's a coincidence of the arithmetic, not a deep truth, but the useful result is real: re-weighting the axis i said i'd underrated didn't flip the answer, because A was already joint-best on height.

Two things did move.

The runner-up changes from B to D (303, up from 294). D is the 8.5x8mm low-DCR part, and it gains because punishing height properly hurts it less than it hurts C.

The margin narrows from 43 points to 34. C, the low-DCR part i'd originally been drawn to, falls further to 273.

#### so the decision moves inside the family, not between candidates

The [land-pattern property](#the-downside-of-a) is what actually pays off here. Seven heights, one 2.35x3.50mm footprint. Applying the existing gates (Isat $\geq$3A, Irms $\geq$2.5A) to the whole family:

| part | H | DCR | Isat | Irms | passes gates? |
| --- | :---: | ---: | ---: | ---: | :---: |
| APH0615 | 1.3mm | 175mΩ | 2.70A | 1.80A | fails both |
| APH0618 | 1.6mm | 155mΩ | 3.32A | 2.00A | fails Irms |
| APH0620 | 1.8mm | 145mΩ | 3.34A | 2.31A | fails Irms |
| APH0624 | 2.2mm | 101mΩ | 3.32A | 2.51A | passes |
| APH0630 (as-built) | 2.8mm | 68mΩ | 4.57A | 3.91A | passes |

The gates do the work. APH0624 is the only part flatter than as-built that survives them: 0.6mm off, one stuffing change, zero layout change.

And i'm not relaxing the Irms gate to reach APH0620 at 1.8mm. The true RMS load is ~1.7A, so 2.31A would be 1.36x and "fine".

But the gate came out of the research derivation, and [the last time i scored a requirement instead of gating on it](../design-choices/submodules.md#identify-and-the-mistake) i picked an option that didn't satisfy it. If 1.8mm turns out to be worth reopening, that's a deliberate re-derivation of the gate, not a nudge.

#### what 0.6mm costs

| | APH0630 | APH0624 | |
| --- | ---: | ---: | --- |
| height | 2.8mm | 2.2mm | -21% |
| DCR | 68mΩ | 101mΩ | |
| loss at the 2.02A worst case | 0.277W | 0.412W | +0.135W onto the buck's pour |
| Isat margin vs the 2.47A peak | 1.85x | 1.34x | |
| Irms margin vs ~1.7A actual | 2.3x | 1.48x | |
| LCSC stock | 59,200 | 1,500 | the real cost |

Stock is what makes this a genuine trade and not a free win. 1,500 pieces at 2 per tile is 750 tiles: fine for me, thin for something other people are meant to build, and it's the same single-source shape already flagged on [the pogo connectors](../chips.md).

The 0.135W is the honest engineering cost. The 1.5k is the one that would actually stop a build.

Isat still isn't a regression against what's written down. The [gotcha above](#big-buck-tps54302-u6) was authored assuming a 3A part, and 3.32A is still better than that. It just gives back most of the improvement A had over it.

#### result

L2 and L3 both -> **APH0624T100M**, LCSC **C19634013**.

Same land pattern, so [the one-part-for-both reasoning](#the-l2-question-one-part-or-two) is untouched: still one BOM line, one setup fee, and L2 is still absurdly over-specced at 3.32A Isat against a 0.77A peak. Nothing about the layout changes.

Keep the 4.8mm z-clearance anyway. It costs nothing, and it's what makes APH0630 a stuffing-level fallback if the 1.5k stock evaporates. Given the numbers above, that's the escape hatch i actually expect to need.

Still open: the original brainstorm filtered 34 candidates with height weighted 6. With it at 9 the *catalogue* search deserves redoing, because there may be a flat-and-wide part outside the APV family that beats this. Flat and high-current means bigger core area, and area is now cheap. That's a sourcing pass, not a blocker.

### To do
- [ ] L2 = L3 = APH0624T100M, LCSC C19634013: stuffing change from C5349698, same footprint `Inductor_SMD:L_APV_APH0630`
- [x] ~~L2 = L3 = APH0630T100M, LCSC C5349698~~: superseded by the height re-weight above, footprint unchanged
- [ ] Re-run the catalogue search with height weighted 9, looking for flat-and-wide outside APV
- [ ] Second-source APH0624 or accept APH0630 as the stuffing fallback (1.5k stock)
- [x] LCSC / MPN / Manufacturer fields set to match the rest of the BOM. The parts-without-sourcing count is now 41, and what's left is the deliberate exclusions plus R30/R31
- [x] APH0630 datasheet pulled into `Refrences/datasheets/APH0630-10uH-inductor.pdf`
- [ ] Confirm at layout that both land patterns clear the buck's copper pour without eating it, because the pour *is* the heatsink on this package
- [ ] Leave 4.8mm of z-clearance over the footprint so the taller APH0650 stays a stuffing option
- [ ] Place L2 and L3 apart, and rotate one 90$^\circ$ to the other, see below

#### does using one part for both share noise?
Not electrically: two separate inductors on two separate nets, and the shared BOM line is a purchasing fact and nothing else. But there is a coupling story here:

- The real shared paths are PD+ and the ground return, and they exist whatever parts i pick. Both bucks chop current out of the same input node, and whatever impedance is common to both is the coupling.
- The two ICs beat against each other. Each TPS54302 free-runs at 400kHz typ but with a 290-510kHz spread, unsynchronised, so the difference frequency can land anywhere from near-DC to 220kHz. That comes from using two of the same IC, which was already the design.
- Where sharing the part genuinely matters is magnetic coupling, and it's a placement effect. Identical parts have identical cores and geometry, and the natural habit is to place identical parts in the same orientation, which *maximises* mutual inductance. Rotating one 90$^\circ$ costs nothing and removes it deliberately.

The direction is what makes this worth caring about. L3 carries 0.938A p-p of ripple for the LED rail, and L2 is the head of `+5VA -> MAX40203 -> BS+ -> LDO -> +3V3 -> 30 hall sensors -> ADC`, [the chain that isn't characterised end-to-end anywhere](#clean-buck-tps54302-u5). L3 into L2 is the coupling direction to design against.

The datasheet's answer is *"closed magnetic circuit design reduces leakage flux"* (metal-alloy molded core, which is genuinely the good construction for this), but no leakage-flux number is published, only the adjective.

So that's a reason to place carefully, not a reason to stop worrying. It goes on the same list as the LDO's missing noise spec: things where the part is probably fine and the datasheet won't say so.

### Carry-forward
- [chips](../chips.md) needs a BOM line for the inductors. Like the level shifter, they've never had one.
- The [big buck gotcha](#big-buck-tps54302-u6) about Isat vs the IC current limit is updated above, and the numbers in that bullet (3A) are now stale in a good way.
- The 43-parts-without-sourcing count drops to 41. The rest are the deliberate exclusions (VoidSwitch, DNP, mechanical).

## 3V3 LDO: TLV76733DRVR (U7)

!!! correction "Header corrected: the part below is the wrong chip"
    Written as XC6220B331MR, but the as-built part is a **TLV76733DRVR**.
    The datasheet refs and both math sections below are the *old* part's: see [the revisit](#revisit-the-part-is-a-tlv76733-not-an-xc6220-and-it-changes-three-conclusions) at the end of this section for what actually changed.

3.3V for MCU + hall sensors + mux, from BS+ so it exists pre-PD.

<div class="superseded" markdown>

Written about the XC6220B331MR. -> [As-built: TLV76733DRVR](#revisit-the-part-is-a-tlv76733-not-an-xc6220-and-it-changes-three-conclusions)

### Datasheet refs
- Torex XC6220. Output is factory-fixed by the `331` code, no FB pin, nothing to tune.
- VIN abs max 6.5V. VCE abs max 6.5V, VCEH 1.2-6.0V.
- Dropout 110mV max @ 1A. Current limit 1005mA min. PSRR 50dB @ 1kHz.
- $\theta$JA = 166.67$^\circ$ C/W (derived from the p.26 Pd-vs-Ta curve, self-consistent at both endpoints).
- Datasheet design ceiling TJ = 125$^\circ$ C, thermal shutdown 150$^\circ$ C typ.

### Math: dropout (not the constraint)
5.0 - 3.3 = 1.7V available against 110mV worst-case dropout at 1A, so ~15x margin. Dropout is a non-issue.

### Math: thermal (this *is* the constraint)

$$
P_d = (V_{\text{in}} - V_{\text{out}}) \cdot I_{\text{out}} = 1.7 \cdot I_{\text{out}}
$$

$$
T_J = T_a + P_d \cdot 166.67
$$

| Iout | Pd | TJ @ 25$^\circ$ C | TJ @ 45$^\circ$ C |
| --- | --- | --- | --- |
| 200mA | 0.34W | 82$^\circ$ C | 102$^\circ$ C |
| 250mA | 0.425W | 96$^\circ$ C | 116$^\circ$ C |
| 300mA | 0.51W | 110$^\circ$ C | 130$^\circ$ C (over 125$^\circ$ C) |
| 400mA | 0.68W | 138$^\circ$ C (over 125$^\circ$ C) | 158$^\circ$ C (past shutdown) |

The safe steady-state ceiling is ~250mA at room ambient, and less inside a closed case. The 400mA figure from the load budget puts it past its own 125$^\circ$ C design point and into thermal-shutdown territory.

### Result / parts (as-built)
VIN = BS+. CE is tied to VIN via R12 0Ω (VCEH 1.2-6.0V, and CE must never float on the B-series: "open = undefined state").

~~C24 10$\mu$F in / C23 4.7$\mu$F out, exactly the pairing Torex characterises for the 3.00-3.50V row. Plus C41 100$\mu$F bulk on BS+.~~

As-built the board says C24 = 1$\mu$F, C23 = 4.7$\mu$F, and C41 is now 1$\mu$F on `+5VA` (U9's C_IN), not 100$\mu$F on BS+.

So the "exactly the pairing Torex characterises" claim is not true as drawn. Confirm 1$\mu$F input is acceptable for the XC6220, or change one of the two.

The C41 change is deliberate and good, see [attach inrush](comms.md#attach-inrush-the-10µf-problem).

### Notes / gotchas
- This is why the comparator trip has a ceiling. BS+ is pulled up toward the trip voltage by Q1 during the handoff, and BS+ is this part's VIN.
    - VIN abs max is 6.5V, so the trip must stay below it. See the detector section: this single number is what makes the board's 5.73V right and the research's proposed 7.36V destructive.
- Bank-gating the hall sensors is load-bearing, not an optimisation. 30 sensors at 9mA worst case is 270mA on its own, before the MCU, which alone lands in the red rows above.
    - Cross-check against [keys](keys.md#sensor-bank-power-gating), where the other half of the problem is that the sensor's power-on settling time isn't specified.
- No output noise specification exists in this datasheet. It's not a missing number i failed to find: there is no such row and no noise-density graph.
    - The original [LDO selection](../design-choices/power.md#33v-ldo) scored "output noise" at weight 10, the heaviest row in that table, against something unpublished.
    - That doesn't change the pick, but the low-noise claim is currently unevidenced and the ADC chain is downstream of it.
- ~~C41 at 100$\mu$F is fine electrically but see [the footprint defect](#bulk-caps-and-the-footprint-defect).~~ C41 is now 1$\mu$F on `+5VA` (U9's C_IN). It left BS+ entirely, which fixed the attach inrush *and* removed it from the footprint defect list.

</div>

### Revisit: the part is a TLV76733, not an XC6220, and it changes three conclusions

Everything above this line was written about the wrong chip. [Review F14](../review/schematic-review-2026-08-08.md) caught it and it sat unfixed. As-built:

| | documented | as-built |
| --- | --- | --- |
| part | XC6220B331MR (Torex) | **TLV76733DRVR** (TI) |
| LCSC | - | **C2848334** |
| package | SOT-25, 5-pin, no pad | WSON-6 2x2mm, exposed pad and thermal vias |
| enable | CE, 6.0V ceiling | EN, 16V ceiling |

The swap is an improvement on every axis that matters here, but three things written above are now wrong.

#### 1. Thermal: the constraint mostly goes away

R$\theta$JA went from 166.67 to 77.7$^\circ$ C/W (TI's DRV figure, the exposed pad is doing the work). Same Pd = 1.7 * Iout:

| Iout | Pd | TJ @ 25$^\circ$ C | TJ @ 40$^\circ$ C | *(was, XC6220 @ 25$^\circ$ C)* |
| --- | --- | --- | --- | --- |
| 250mA | 0.425W | 58$^\circ$ C | 73$^\circ$ C | *96$^\circ$ C* |
| 400mA | 0.68W | **78$^\circ$ C** | **93$^\circ$ C** | *138$^\circ$ C (over 125$^\circ$ C)* |
| 500mA | 0.85W | 91$^\circ$ C | 106$^\circ$ C | - |
| 640mA | 1.09W | 110$^\circ$ C | **125$^\circ$ C** <- ceiling | - |

The 400mA load-budget figure now lands at 78$^\circ$ C instead of 138$^\circ$ C. The ceiling moves from ~250mA to ~640mA at 40$^\circ$ C ambient, so the real load sits at 1.6x margin instead of 1.6x *over*.

This means [bank-gating the hall sensors is no longer survival](keys.md#sensor-bank-power-gating). That section says *"Gating was survival, not optimisation"*, and it was, against the XC6220.

Against the TLV767, 30 sensors at 270mA is 35$^\circ$ C of rise and entirely fine. Gating is now a power optimisation, which is a much weaker reason to carry its complexity, so that decision deserves re-opening on its own terms.

#### 2. The output-noise gap is closed

The note above says *"No output noise specification exists in this datasheet... the low-noise claim is currently unevidenced and the ADC chain is downstream of it."* TI publishes both:

- Output noise: 60 $\mu$VRMS
- PSRR: 70 dB @ 1 kHz, 46 dB @ 1 MHz, with curves vs IOUT, VIN and CFF

Against an 806 $\mu$V LSB:

| | |
| --- | --- |
| output noise | 60 $\mu$VRMS = **0.07 LSB** |
| PSRR at the clean buck's 400kHz | ~50 dB |
| 20mVpp of buck ripple reaches the rail as | ~60$\mu$V |

This retires the "[not characterised end-to-end](#clean-buck-tps54302-u5)" flag. That claim rested on the LDO having a single 50dB PSRR point and no noise spec. The part actually fitted has both, and the numbers are two orders of magnitude below one LSB.

Combined with [the settling analysis](keys.md#what-the-rp2350-side-contributes-and-it-is-not-what-i-assumed), the ADC path is now characterised on both halves: impedance/timing *and* supply noise.

[Review F6](../review/schematic-review-2026-08-08.md) on ADC_AVDD is still open, and is now the only unquantified thing left in that chain.

#### 3. Dropout is much worse than claimed, and still fine

"110mV worst-case dropout at 1A -> ~15x margin" was the Torex number. TI's is 0.9V typ / 1.4V max at 1A in the DRV package, 13x worse.

It still isn't the constraint, but the margin is nothing like 15x:

| worst case | |
| --- | --- |
| VBUS min | 4.75V |
| Q1 Rds(on) | ~75mV |
| BS+ | ~4.68V |
| available | 4.68 - 3.3 = 1.38V |
| dropout at the real 400mA load | ~0.56V max, scaled from the 1A figure |
| margin | ~2.5x, not 15x |

Worth restating because at the full 1A rating the margin would be 1.38V against 1.4V max, which is gone. The part is fine *because the load is 400mA*, not because the headroom is generous.

#### and two things that quietly got better
The cap worry evaporates. The note above flags that as-built C24 = 1$\mu$F / C23 = 4.7$\mu$F isn't "the pairing Torex characterises", but it isn't a Torex part.

TI wants CIN $\geq$ 1$\mu$F and COUT 1-220$\mu$F, ESR 2-500mΩ, so as-built is correct as drawn and needs no change.

EN has real margin now. R12 (0Ω) ties EN->BS+, and the TLV767's VEN tolerates 16V (abs max 18V) against BS+'s 5.95V worst case.

The XC6220's CE ceiling was 6.0V, the *same* number as the [accepted 5.95V risk](#accepted-risk-595v-on-a-60v-part) on the ideal diode. That coincidence is gone, and only U9 still sits against 6.0V.

#### carry-forward
- [chips](../chips.md) still lists XC6220B331MR with the SOT-25/CE description
- [schematic-checklist](../schematic-checklist.md) says "5-pin SOT-25 with a CE pin"
- [keys](keys.md#sensor-bank-power-gating): the gating rationale needs re-deriving, per above
- [design-choices/power](../design-choices/power.md#33v-ldo) selected the XC6220B33**2**MR (300mA, SOT-23-3), a *third* part
    - That matrix scored "output noise" at weight 10 against an unpublished number
- The datasheet is in `Refrences/datasheets/TLV76733-ldo.pdf`

## Ideal diode: LM66100 (U9)

ORs the clean buck's 5V onto shared BS+ with near-zero drop, and blocks reverse current from BS+ back into the buck.

### What is it actually blocking?

U9 does rail sequencing as well as OR-ing.

Pre-PD, Q1 is on so BS+ ~ VBUS ~ 5V, Q2 is open so PD+ is dead, and U5's EN (from U11B) is low so the clean buck is off and `+5VA` is 0V. Without U9, BS+ has a path straight through the dead buck:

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

The mirror case is Q1's. Post-PD its body diode (anode BS+, cathode VBUS) is reverse-biased at BS+ 5.05V vs VBUS 20V, so BS+ can't push back that way either.

A plain Schottky would block this too. The *ideal* part buys ~0.4V of BS+ headroom and ~0.11W at 300mA.

Neither is load-bearing: the LDO has ~1.6V of headroom either way, and with no PD, BS+ comes from Q1 without going through U9 at all. The reason the part exists is the blocking, not the drop.

The ideal part is used because SC-70-6 is smaller and cheaper than an SMA Schottky.

### Re-select: MAX40203 → LM66100

MAX40203 was replaced. Four reasons, and none of them is current, see below.

| | MAX40203 (was) | LM66100DCKT (now) |
| --- | --- | --- |
| LCSC | C5668579 | C2832141 |
| Price | \$0.77 | \$0.17 |
| Stock | 879, single listing | 1123 |
| Package | WLP-4, 0.35mm chip-scale | SC-70-6, leaded |
| RON | ~260-375mΩ (52mV typ / 75mV max @ 200mA) | 110mΩ max @ 5V |
| IQ | 300nA | 150nA |
| Current | 1A | 1.5A |
| Abs max | 6.0V | 6.0V (VIN, VOUT *and* CE) |

- Stock was the trigger: 879 units from one listing isn't a supply you build on.
- WLP-4 0.35mm chip-scale carried an open fab question: *"confirm the assembly tier places 0.35mm WLCSP, and what trace/space (and possibly via-in-pad) it forces on the stack-up. That may cost more than the part does."* SC-70-6 deletes it. The package is worth more than the money.
- The old goal line's "near-zero drop" never matched the part. 52mV typ at 200mA is ~260mΩ, worse than the LM66100's 110mΩ max at 5V.
- The quiescent-current argument survives, inverted. MAX40203 was picked over MAX40200 on 300nA vs 7$\mu$A ("the right call when many tiles idle on a shared always-on bus"), and LM66100's 150nA beats the incumbent by 2x.

Current was never the sizing driver, which nearly sent this the wrong way. U9 only carries current *post*-PD, when it feeds the LDO (~300mA). Pre-PD, BS+ comes from Q1 (AO3401A, ~4A) and U9 is reverse-blocking, carrying nothing. So the submodule load never passes through it and 1A was never a constraint.

### Result / parts (as-built)

| pin | net | note |
| --- | --- | --- |
| 1 VIN | `+5VA` | C41 1$\mu$F local (datasheet section 10 C_IN) |
| 2 GND | GND | |
| 3 CE | BS+ via R15 0Ω | section 8.3.2 Always-ON RCB: *"By connecting the CE pin to VOUT, this allows the comparator to detect reverse current flow."* |
| 4 N/C | GND | *"can be tied to GND or left floating"* |
| 5 ST | R83 100kΩ -> +3V3, and `BS+ SRC` to a GPIO | open-drain status |
| 6 VOUT | BS+ | |

CE -> VOUT is the trap, and getting it wrong fails silently. CE is active-low, so tying it to GND doesn't disable the part, it enables it as a plain load switch with no reverse blocking at all.

BS+ then backfeeds through the dead buck into PD+ as described above, with no visible symptom since BS+ stays live and the LDO runs. That's the worst shape of failure this design can have. CE goes to VOUT.

Don't copy TI's pull-up rail. Figure 14 pulls R_ST to VOUT because their logic sits at VOUT level.

Here VOUT is BS+ at ~5V and RP2350 GPIO abs max is IOVDD+0.3 = 3.6V. ST is open-drain, so the pull-up rail sets the logic level for free: +3V3, not VOUT.

### `BS+ SRC`: what the status pin buys

ST is low when the device is disabled, Hi-Z when enabled. In RCB mode:

- ST low -> reverse-blocking -> `+5VA` is *not* feeding BS+ -> running off VBUS through Q1 (pre-PD)
- ST high -> conducting -> the clean buck is feeding BS+ (post-PD)

That reads out in hardware which side of the handoff BS+ is on, on a board where four sessions went into cold-start bring-up bugs. It also turned out to be the safety interlock for the submodule power question, see [submodules](../design-choices/submodules.md).

Named `BS+ SRC`, not "BS+ Sense", because it reports *source selection*, not a voltage, and "sense" invites someone to read it as an analog rail measurement.

### Accepted risk: 5.95V on a 6.0V part

BS+ tracks VBUS until Q1 opens, so BS+max = the comparator's UTP = 5.95V, against LM66100's 6.0V abs max and 5.5V *operating* max.

That leaves 50mV of margin on three pins (VIN, VOUT, CE), and the risk is accepted. It's deliberate, not an open item.

It can't be designed out, and the arithmetic is what makes that certain: LTP has to be at least 5.68V to clear vSafe5V's 5.5V ceiling plus the $\pm$157mV error budget, and UTP sits above LTP by the hysteresis, so UTP > 5.68V > 5.5V.

UTP can never be below 5.5V while LTP is above it. Tuning the divider or hysteresis can't change that, since the two constraints point in opposite directions, and external parts don't help either:

- Series element: at 5.95V no current flows through U9, so a series element drops nothing there, and where current does flow it only costs headroom.
- Shunt clamp: the window between the highest legitimate BS+ (5.95V) and abs max (6.0V) is 50mV, narrower than any zener or TVS tolerance ($\pm$5% alone).

It's acceptable because 5.95V is inside the 6.0V abs max and the exposure lasts a few ms during the PD ramp.

C45's gate soft-start on Q1 limits di/dt, which damps inductive overshoot. The remaining exposure is ringing past 6.0V, which is real but small.

If this ever needs closing, only a >6V part does it:

| part | LCSC | |
| --- | --- | --- |
| `TPS2120` | C1850326 | 2.8-22V, 3A, 62mΩ, DSBGA-20 1.5x2mm, \$1.23 |
| `LM74800Q` | C3215600 | 3-65V, controller + external FET |

TPS2120's footprint is actually smaller than SC-70-6, but it puts me back in chip-scale, which is what the swap was partly done to escape.

### Notes / gotchas
- Reverse blocking turns off at ~26mV of reverse bias with sub-$\mu$A leakage at 125$^\circ$ C. That's the behaviour the whole hotplug-safe OR-ing scheme depends on, and it's well characterised.
- The handoff dip is real and bounded. `VON = -80mV` worst case means U9 only conducts once VOUT falls 80mV below VIN.
    - At the trip BS+ is ~5.93V and +5VA is 5.08V, so U9 stays off until Q1 opens and BS+ droops to ~5.00V.
    - With C24's 1$\mu$F (as-built, not the 10$\mu$F this page used to claim) and ~300mA of LDO load that takes ~3.1$\mu$s, and the LDO has ~1.6V of headroom, so nothing notices.
    - This is the number behind [checklist section 3](../schematic-checklist.md)'s "hold-up caps on bootstrap to cover the $\mu$s comparator->buck handoff".

> ⚠ **Corrected (2026-08-20).** This bullet anchored four reviews into missing the fifth cold-start latch.
>
> The 3.1$\mu$s only holds when +5VA is *already up*, i.e. a steady-state renegotiation.
>
> At the **first** handoff +5VA is 0V (the buck's VIN was PD+, born at the same instant Q1 opens), and the real gap is $\geq$6ms against ~65$\mu$s.
>
> Full story and the fix (U5's VIN moves to VBUS, after which this bullet becomes true as written): [clean-buck revisit](#revisit-2026-08-20-the-first-handoff-kills-bs-and-the-fix-is-moving-vin-to-vbus).
- No chatter. Steady-state drop once conducting is `I * RON` = 33mV at 300mA, and VOFF's window is 0-80mV *positive*, so the operating point sits inside the hysteresis band.
- The old symbol was `Analog_Switch:MAX40200ANS` with a `MAX40203` Value. The BOM pulls Value, so symbol, footprint, Value and LCSC all have to move together.

## Reference: TLV431 (U10)

Stable 1.24V for the detector to compare against, alive the instant VBUS exists.

### Math: bias resistor (R21 = 20kΩ from VBUS)

$$
I_{K(5\text{V})} = \frac{5 - 1.24}{20\text{k}} = 188\,\mu\text{A}
$$

$$
I_{K(20\text{V})} = \frac{20 - 1.24}{20\text{k}} = 938\,\mu\text{A}
$$

$$
P_{(20\text{V})} = (938\,\mu\text{A})^2 \cdot 20\text{k} = 17.6\,\text{mW}
$$

That's 28% of a 0402's ~62.5mW.

The floor that matters is IK(min) = 80$\mu$A MAX for C/I grade (the front-page "80$\mu$A typical" is misleading, Table 5.5 says 55 typ / 80 max). 188$\mu$A is 2.35x that max at the worst-case low supply.

The research proposed 24kΩ (157$\mu$A, 1.96x). 20kΩ is the better of the two: more regulation margin for 3mW more dissipation.

### Notes / gotchas
- VKA abs max is 7V against a rail that reaches 20V. R21 is all that protects this part from the 20V rail, so any rework or BOM change that shorts or removes it kills the reference. Put a note on the schematic.
- Biased from VBUS, not +3V3. This was [snag 2](implementation.md#snags-round-2-cold-start-bring-up-a-second-review-pass-caught-these) and it's the whole reason the detector doesn't latch off at cold start.
- C37 = 1nF on the cathode is the one thing here i'd question.
    - The datasheet default is *no* cathode capacitor ("internally compensated to be stable without an output capacitor"), and Figure 5-18 maps an unstable band at VKA=VREF from roughly 6nF to 400nF. 1nF is below that band, so it should be stable.
    - Those boundaries are read visually off a log-log plot though, and are only good to about a factor of 2. 1nF is within ~6x of an estimated edge.
    - Cheapest fix: make C37 a DNP footprint and leave it empty, which is what the datasheet recommends anyway. If it stays, scope +1V24ref for oscillation at both 5V and 20V.
- R27 (0Ω) straps REF->cathode for the plain 1.24V two-terminal config. R28 is a DNP footprint for a future divider.
- In this config REF can't float, so the "REF needs $\geq$0.5$\mu$A" requirement is met automatically.

## Threshold detector: LM2903 (U11)

### Goal
Decide "VBUS is still vSafe5V" vs "VBUS has been negotiated up" entirely in hardware, and drive three things: Q2's gate, Q3's base, and a clean 3.3V buck enable.

### Datasheet refs
- TI SLCS005AH. Supply 2-30V (non-B), covers 5-20V from VBUS directly.
- Output is open-drain NPN, and its abs max (36V) doesn't depend on VCC, which is what legally lets one channel's output ride VBUS while the other rides 3V3.
- VIO 15mV max full-range (non-B). IIB 500nA max. Response 0.3-1.3$\mu$s (irrelevant here, ~1000x faster than anything this does).

### Math: divider and trip

R30 35.7kΩ / R31 10kΩ off VBUS (both $\pm$0.1%), hysteresis from R22 5.1kΩ and R46 1MΩ. The divider ratio $k$ and the feedback fraction $f$:

$$
k = \frac{R31}{R30+R31} = \frac{10}{45.7} = 0.21882
$$

$$
f = \frac{R22}{R22+R46} = \frac{5.1\text{k}}{1.0051\text{M}} = 0.005074
$$

Hysteresis is on the reference side, not the divider side: R22 from the +1V24 ref to U11A's + input, R46 from U11A's output back to that node:

$$
\text{out LOW:}\quad V_+ = 1.24(1-f) + 0.1f = 1.23422\,\text{V}
$$

$$
\text{out HIGH:}\quad V_+ = 1.23371 + f \cdot V_{\text{BUS}}
$$

$$
\text{falling (out LOW):}\quad k \cdot V = 1.23422 \to \text{LTP} = 5.640\,\text{V}
$$

$$
\text{rising (out HIGH):}\quad k \cdot V = 1.23371 + f \cdot V \to \text{UTP} = \frac{1.23371}{k-f} = 5.772\,\text{V}
$$

The band is 132mV.

### Result
LTP ~ 5.640V, UTP ~ 5.772V, band ~ 132mV.

### The margin question (read this one)
Two ceilings bracket this trip, and they aren't symmetric, which is the thing the original design got backwards:

| Bound                              | Value | What happens if exceeded |
| ---                                | ---   | --- |
| vSafe5V max (USB-C)                | 5.5V  | Trips early: Q1 opens, Q2 closes, PD+ = 5.5V, the clean buck enables into dropout, and the LDO still has 2V of headroom. Degrades gracefully |
| LM66100 abs max (any pin to GND)   | 6.0V  | BS+ peaks at UTP because Q1 holds it there until the trip. Damaged part |

That puts the margin on the 6.0V side. The old 44.2k/12.2k put 181mV on the graceful side and 52mV on the destructive one, so the protection was piled on the failure that doesn't matter.

| | LTP | UTP | vs 5.5V | vs 6.0V | band |
| --- | :---: | :---: | :---: | :---: | :---: |
| 44.2k / 12.2k, R22 10k | 5.681 | 5.948 | 181mV | 52mV | 267mV |
| 35.7k / 10k, R22 10k | 5.615 | 5.877 | 115mV | 123mV | 261mV |
| 35.7k / 10k, R22 5.1k | 5.640 | 5.772 | 140mV | 228mV | 132mV |

Two changes got there, and the second one is the bigger lever:

1. Re-centre the divider. 12.2kΩ doesn't exist (it isn't an E-series value, E96 has 12.1k and 12.4k), so the old BOM line was unbuyable in any package or tolerance. 35.7k/10k is the nearest pair that both exists in $\pm$0.1% and moves the band toward the middle of the window.
2. Narrow the hysteresis. The 267mV band was using over half the 500mV window between the two limits. This page previously only considered widening it (and correctly concluded there was no room). Narrowing it buys margin on both sides at once, and it's one resistor.
    - Reducing R22 rather than raising R46 also halves the reference-side source impedance, which cuts the IIB term.

### Error budget

With TLV431B ($\pm$0.5%) fitted and $\pm$0.1% divider resistors:

| Source | On the trip point |
| --- | --- |
| LM2903 VIO 15mV / k | $\pm$68.6mV |
| TLV431B VREF $\pm$0.5% / k | $\pm$28.3mV |
| IIB 500nA * (35.7k // 10k = 7.81k) / k | $\pm$17.9mV |
| IIB 500nA * (R22 // R46 = 5.07k) / k | $\pm$11.6mV |
| R30/R31 at $\pm$0.1% | $\pm$5.6mV |
| RSS | $\pm$77mV |
| linear worst case | $\pm$132mV |

| | worst case, linear | limit |
| --- | --- | --- |
| LTP | 5.640 - 0.132 = 5.508 V | above 5.5 |
| UTP | 5.772 + 0.132 = 5.904 V | below 6.0 |

Both limits hold even at linear worst case, where the old values blew through both. The UTP miss was an abs-max violation (a damaged part), not just a mis-sequence. That was the real defect here, and it's closed.

VIO is now the dominant term: $\pm$68.6mV of the $\pm$77mV RSS. Tightening resistors further buys nothing ($\pm$0.1% contributes $\pm$5.6mV), so don't spend money on $\pm$0.05% parts. If this ever needs more margin it wants a lower-offset comparator, not better passives.

### Parts

| Ref | Value | LCSC | Stock | Note |
| --- | --- | --- | --- | --- |
| R30 | 35.7kΩ $\pm$0.1% $\pm$25ppm | `ARG02BTC3572` C2681604 | 8,000 | |
| R31 | 10kΩ $\pm$0.1% $\pm$25ppm | `ARG02BTC1002` C2902636 | 20,585 | same family |
| R22 | 5.1kΩ $\pm$1% | `0402WGF5101TCE` C25905 | 11.0M, Basic | was 10kΩ. E24 not E96 deliberately: R22 only sets the hysteresis fraction, so a $\pm$1% part moves UTP by 1.4mV. The E96 4.99k equivalent is Extended and would add a \$3 setup fee for nothing |
| R46 | 1MΩ | *(unchanged)* | | |

Divider current at 20V is 438$\mu$A (was 355$\mu$A) and R30 dissipates 6.8mW against a 62.5mW 0402 rating. Both are non-issues.

U11B's trip moves too, from 5.732V to $1.24/k = 5.667\,\text{V}$. It has no hysteresis and only enables the clean buck, which can't regulate below ~7-9V in anyway, so it sits in dropout either side of that number. No consequence. *(The 7-9V figure is wrong: regulation actually starts ~5.2V, see [the erratum](#revisit-2026-08-20-the-first-handoff-kills-bs-and-the-fix-is-moving-vin-to-vbus). And once that revisit is applied U11B no longer drives the buck at all, so this paragraph goes moot with it.)*

### Notes / gotchas
- VCC = VBUS (pin 8). It's powered from a node its own outputs can't switch off.
    - This is the fix for [the comparator-eats-its-own-tail snag](implementation.md#snags-what-bit-me) and the single most important topological property on this sheet.
- U11B has no hysteresis. It taps the raw +1V24ref (pin 6) while U11A taps the R22/R46 node, so the buck enable trips at a hard 5.732V in both directions and can in principle chatter right at the threshold.
    - In practice VBUS ramps monotonically through it during negotiation and the buck's own 5ms soft-start swamps any dither, so this is deliberate and fine. If `+5VA EN` is ever seen oscillating, this is why.
- Where the research was wrong, and why. It derived a 7.36V trip with 47k/10k + 200k hysteresis, and on comparator grounds alone that's a better design: 1.08V of margin to vSafe5V instead of 180mV.
    - But it only ever saw the LM2903 and TLV431. It couldn't know that BS+ is dragged to the trip voltage by Q1 during the handoff, and BS+ feeds an LDO with a 6.5V absolute maximum.
    - A 7.36V trip would put 7.36V on a 6.5V part. The board's 5.73V is correct and the research isn't, a good reminder that a per-chip read can't see a system constraint that lives two parts away.

## Q1: VBUS→BS+ switch (AO3401)

Feeds BS+ from raw VBUS below the trip. Default ON with no drive present (that's what lets a cold tile get its first 5V), fully OFF above the trip.

### Math: the off-state divider (the session-3 fix)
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
- Vgs abs max is $\pm$12V and Q1 only ever conducts below ~6V, so in normal operation Vgs never gets past -5.95V. No clamp needed for that.
- Single-fault case though: if Q3 loses base drive (open R33, failed Q3) while VBUS is at 20V, R35 pulls the gate to GND and Vgs = -20V, way past $\pm$12V. A BZX84C10 gate-source clamp costs about a cent and closes that off. Q2 already has one (D4), Q1 doesn't. Add it.
- C45 (1nF, gate->BS+) is Miller soft-start on the drain.
- The two AO3401A datasheets in the folder disagree (Vgs(th) max -1.3V vs -1.5V, RDS(on) 50 vs 65mΩ, IDM -27A vs -19A). LCSC doesn't guarantee which die you get, so everything above uses the worse number of each pair.

## Q2/Q3/D4: VBUS→PD+ switch (AO4407A + BC857 + BZX84C10)

### Goal
Connect VBUS to the HV rail above the trip. Default OFF. Carries full port current, up to ~4A at 20V under the 80% rule.

### Math: gate drive
U11A's open-drain output sinks node X (shared by R29/R32/R33/R46). R32 100kΩ pulls node X to VBUS, and R29 10kΩ sits between node X and Q2's gate.

- Off (U11A released): node X -> VBUS, Vgs ~0
- On (U11A sinking): node X -> ~0.1V, so Vgs -> -VBUS, clamped by D4

D4 BZX84C10 (anode at gate, cathode at VBUS) clamps Vgs at -9.4 to -10.6V. AO4407A's abs max is $\pm$25V, so the clamp isn't strictly needed on this FET (unlike the AO3401A positions). It costs nothing and bounds the gate drive.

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

That's the soft-start into the downstream bulk. It matters because USB caps a sink at 10$\mu$F at the connector before attach, so anything bigger has to come up behind a controlled ramp.

[implementation](implementation.md) says "C44 + C45, 1nF each", but as-built C44 is 100nF (C45 is 1nF). 100nF is the better value, since 1nF would give a 10$\mu$s ramp, which is nearly a hard switch into the PD+ bulk. The board wins, the older note is stale.

### Q3 (BC857 PNP)
Emitter at VBUS, base pulled to VBUS by R47 100kΩ, driven from node X through R33 10kΩ. When U11A sinks node X:

$$
I_b = \frac{20 - 0.7 - 0.1}{10\text{k}} = 1.92\,\text{mA}, \quad h_{FE,\min} = 125 \to I_c \text{ capability } 240\,\text{mA}
$$

That's vastly more than the ~20$\mu$A needed to hold Q1's gate up through R36. R47 is the leakage / deterministic-off path added in session 4.

## HV per-side switches: picking the FET

Four per-edge switches plus NPN level-shifters, per [checklist section 3](../schematic-checklist.md). Nothing is drawn yet, so this is a design decision, not an as-built.

The gate-drive topology and passive values already exist in [the FET research](../research/fet-switching-and-gate-drive.md) (section "Switches 3-6"). What was missing was the FET itself, because it couldn't be sized until the per-edge current budget existed. It does now.

### Identify

The research left an explicit question: *"does any single edge realistically carry the full 4-5A ceiling continuously, or is that ceiling a shared/rare/transient case?"* It called that "the single biggest lever" on whether SOT-23 works. The 4-5A number was inherited from the old "80% of a 5A USB port" framing and was never a per-edge number at all.

[The connector decision](../design-choices/module-connectors.md#revisit-i-picked-a-real-connector-and-it-killed-the-custom-cutout-idea) settles it. Each edge is 4x 1A PD+ contacts and 4x 1A GND contacts:

| | value | where from |
| --- | --- | --- |
| Hard ceiling per side | 4A | 4 HV contacts * 1A, the connector's own rating |
| Design target, continuous | $\geq$2A | 50% derate on the contacts (and what i actually want to guarantee) |
| What 2A buys at 9V (the default) | 18W ~ 3.6 tiles downstream | ~5W/tile |
| What 2A buys at 20V | 40W ~ 8 tiles downstream | same |
| Realistic single-tile draw | 0.25A @20V -> 0.56A @9V | ~5W/tile |

So the switch has to do 2A continuous without complaint, and ideally shouldn't be the thing that dies first if someone pushes the connector to its full 4A.

That second half matters more than it looks. If the FET fails below the connector rating, the FET is the weak link, and firmware OCP stops being *protection* and starts being the only thing preventing a fire.

### The thermal axis

The research says "AO3401A is fine at 1-2A". That's true at the datasheet's R$\theta$JA, which is measured on a 1 in$^2$, 2oz copper reference board (`AO3401A-pfet.pdf` p.1, Note A/D). There are four of these at the board edges, in the same region the connectors and key field are already fighting over. Nobody is giving each of them a square inch.

Redoing it with the worse of the two conflicting AO3401A sheets (65mΩ at Vgs=-10V) and iterating for RDS(on) tempco (~+0.5%/$^\circ$ C, so the number you start with isn't the one you end at):

| R$\theta$JA | what that assumes | Tj @ Ta 25$^\circ$ C | Tj @ Ta 40$^\circ$ C |
| --- | --- | :---: | :---: |
| 125$^\circ$ C/W | the datasheet's 1 in$^2$ reference board | 63$^\circ$ C | 78$^\circ$ C |
| 200$^\circ$ C/W | realistic edge copper, 4 parts sharing it | 95$^\circ$ C | 110$^\circ$ C |

110$^\circ$ C against a 150$^\circ$ C limit is 73% of the way there, with RDS(on) already ~35% above its cold value, in a keyboard with 30 RGB LEDs in it. That's not a failure, but it's not headroom either.

At the connector's full 4A it doesn't converge at all: 1.04W cold in a SOT-23 drives Tj up, which drives RDS(on) up, which drives Tj up. That means AO3401A can't survive what the connector can deliver.

### Brainstorm

First, is there a better SOT-23? I went through every 30V P-FET in SOT-23 in the JLC catalogue. They land between 47mΩ and 350mΩ, and AO3401A (C15127, 47mΩ@10V) is at the good end of that and the only Basic part in the class. There's no drop-in upgrade: the package is the limit, not the part.

| | option | package | RDS(on) | LCSC | \$/tile (x4) |
| --- | --- | --- | --- | --- | --- |
| A | AO3401A x4, status quo | SOT-23 | 47mΩ@10V (65mΩ worst sheet) | C15127, Basic | \$0.14 |
| B | AO4407A x4, reuse Q2's part | SOP-8 | 9.5mΩ@10V (13mΩ conservative) | C2841482 | \$0.40 |
| C | 2x AO3401A paralleled per edge | SOT-23 x8 | ~32mΩ effective | C15127, Basic | \$0.28 |
| D | TPS1663 eFuse x4 | SOIC-8 | integrated | TI | ~\$6 |

Option D is the one that lost the [original discrete-vs-eFuse call](../design-choices/power.md#hv-per-side-switches-4-per-tile) on cost. It's in the table because the cost that made it lose hasn't changed, but what it was better at (OCP, soft-start, SOA) is exactly what's under review, so it deserves a re-score rather than being assumed dead. Scored structurally from the earlier entry, not from a fresh datasheet read.

### Select

| Criteria | Weight | A: AO3401A | B: AO4407A | C: 2x parallel | D: TPS1663 |
| --- | :---: | :---: | :---: | :---: | :---: |
| Thermal headroom at 2A continuous | 9 | 4 | 10 | 7 | 9 |
| Survives the connector's full 4A | 8 | 1 | 10 | 7 | 6 |
| Vgs margin, not zener-dependent to survive | 8 | 2 | 9 | 2 | 10 |
| Board area at the edge | 6 | 9 | 5 | 6 | 5 |
| Cost + BOM lines | 5 | 10 | 8 | 7 | 2 |
| SOA margin during the soft-start ramp | 6 | 3 | 8 | 5 | 10 |
| Stock / sourcing | 4 | 10 | 8 | 10 | 5 |
| **Weighted total** | | 222 | **392** | 276 | 329 |

AO4407A x 4 (392 / 460, 85.2%), the part already at Q2.

### Result

Q4-Q7 = AO4407A (C2841482), SOP-8, same LCSC part as Q2.

Thermals at the conservative 13mΩ and SOP-8's ~62$^\circ$ C/W:

| current | P | Tj @ Ta 25$^\circ$ C |
| --- | --- | :---: |
| 2A (design target) | 0.052W | 28$^\circ$ C |
| 4A (connector ceiling) | 0.21W | 38$^\circ$ C |
| 8A (double the connector) | 0.83W | 77$^\circ$ C |

It doesn't just clear 2A, it clears the connector's entire rating without ever becoming the limiting element. The connector is now the limit, which is the correct way round.

Drop across the switch at 2A falls from ~176mV to 26mV. That's irrelevant even on the 9V rail, but it's free.

Three things fall out of this that are worth more than the thermal margin:

- It costs \$0.26/tile and zero BOM lines (4x \$0.099 vs 4x \$0.035), since Q2 is already this exact LCSC part, so there's no new reel and no new extended-part setup fee.
- The $\pm$12V gate problem disappears.
    - The research called AO3401A's $\pm$12V Vgs abs max against a 20V source *"the single sharpest edge in this whole design"*: every AO3401A position is safe only because of its zener, and "remove or misconnect it and the very first PD negotiation above ~12V destroys the gate oxide."
    - AO4407A is $\pm$25V and has 5V of margin unclamped, so the 4x BZX84C10 go from mandatory to margin.
    - I'm keeping them anyway (they're a cent and the clamp resistor is already there for the pull-up), but they stop being load-bearing, which is the difference between a design that survives a misplaced part and one that doesn't.
- The unresolved SOA question gets much more room. The soft-start ramp puts a computed 38.7W instantaneous peak through the FET, which the research flagged as unverifiable from text extraction and said had to be checked against the SOA graph before R_soft/C_soft could be called final. That's a very different conversation in SOP-8 than in SOT-23.

### Gate drive values

The [FET research](../research/fet-switching-and-gate-drive.md) gave `R_pu(Gate-Source) = 39kΩ` and `R_soft = 470kΩ` between the NPN collector and the gate. Drawn as written, the switch never turns on.

With the NPN saturated, R_pu and R_soft form a divider on the gate node:

$$
V_{\text{gate}} = \text{PD+} \cdot \frac{R_{\text{soft}}}{R_{\text{pu}} + R_{\text{soft}}} = \text{PD+} \cdot \frac{470}{509} = 0.923 \cdot \text{PD+}
$$

$$
V_{\text{gs}} = V_{\text{gate}} - \text{PD+} = -0.077 \cdot \text{PD+}
$$

| PD+ | Vgs | vs AO4407A Vgs(th) ~-1.8V |
| --- | --- | --- |
| 9V (the default) | -0.69V | nowhere near, hard off |
| 20V | -1.53V | marginal at best |

The ratio is inverted: R_pu has to be much larger than R_soft, not smaller. The research computed the zener current as `(20 - 10.6)/39k`, which assumes the gate actually reaches the clamp, and it can't with 470k in the path to ground. The two halves of that note were never reconciled.

#### Corrected values

I want Vgs $\geq$95% of PD+ and a ~1ms output ramp.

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
| C_soft (gate->source) | 100nF | 48x the AO4407A's ~2.1nF Ciss, so the ramp is component-set, not process-set |
| Rb (GPIO->base) | 10kΩ | Ib ~253$\mu$A, BC847B hFE min 110 -> 28mA capability vs 4.3mA peak needed |
| Rbe (base->GND) | 100kΩ | deterministic off. BC847 ICBO $\leq$0.1$\mu$A * 100k = 10mV, far below Vbe. Matches R47's role on Q3 |

That gives Vgs = -0.955x PD+. At 9V that's -8.6V (AO4407A specs 9.5mΩ at -10V, so ~10.3mΩ here, no penalty). At 20V it's -19.1V, 76% of the $\pm$25V abs max.

Sanity check on the ramp: the downstream tile presents roughly 54$\mu$F of PD+ bulk, so $I = C \cdot dV/dt = 54\mu \cdot 9/1\text{ms} \approx 0.5\,\text{A}$ inrush. That's the number the soft-start exists to produce.

Quiescent draw while a switch is on is `PD+/(R_pu + R_soft)` = 86$\mu$A at 9V, 191$\mu$A at 20V. For 4 edges that's 0.34-0.76mA, nothing against 270mA of sensors.

#### Dropping the BZX84C10 clamps

Cutting all four, for two reasons (the second decides it):

- AO4407A is $\pm$25V, so the clamp was already downgraded from mandatory to margin when the FET changed. Unclamped worst case is -19.1V, 76% of the rating.
- At the 9V default Vgs is -8.6V, 35% of the rating. The clamp only does anything in the 20V case, which is already behind an explicit firmware flag and a "don't hot-unplug" warning. Spending ~32mm$^2$ to protect a mode the user has to deliberately opt into, on a board where footprints are the binding constraint, is a bad trade.

#### Open: turn-off is ~20x slower than turn-on

Turn-off discharges C_soft through R_pu alone, $\tau_{\text{off}} = 100\text{k} \cdot 100\text{n} = 10\,\text{ms}$. Since the on-ratio *requires* R_pu ~ 20x R_soft, that asymmetry can't be tuned out, it's inherent to the topology. A parallel diode across R_pu would fix it but would also short out R_pu in the on-state, so that's out too.

So the FET spends ~11ms in its linear region, peaking near $I \cdot V/4 \approx 4.5\,\text{W}$ at 2A/9V. Against SOP-8's ~5-15$^\circ$ C/W *transient* thermal impedance at 10ms that's a 20-70$^\circ$ C rise, survivable, and there's no fast-trip requirement now that [OCP is gone](../design-choices/power.md#re-decision-does-this-need-per-edge-ocp-at-all).

Recorded as accepted, not verified: confirming it properly needs the SOA curve, which is graphical.

### The body diode: an open switch only blocks *outbound*

This isn't specific to the AO4407A. It's true of every MOSFET, and it changes what "boundary switches stay open" buys. The [power design-choice](../design-choices/power.md#per-side-control) reads as though an open switch isolates in both directions, and it doesn't.

Every MOSFET has an intrinsic body diode across source-drain that the gate can't control: the die sits on a substrate (the body), the body-drain junction is a PN diode, and in a discrete part the body is internally shorted to the source so it can't float.

For a P-channel (N body, P+ source/drain) the junction is N-to-P, so it's anode at drain, cathode at source:

```
         ┌──────────┐
PD+ ─────┤ S      D ├───── HV_edge
         │    ◄─────┼─── body diode: anode D, cathode S
         └────┬─────┘
              G
```

Turning the gate off stops the *channel*. The diode still blocks PD+ -> HV_edge (correct, the supply can't reach the load) and still conducts HV_edge -> PD+ whenever the edge sits ~0.7V above the local rail.

Both tiles at a joint have identical parts wired identically, so both anodes land on the shared edge net:

- Both off: nothing flows. Both anodes are on HV_edge, nothing drives it, the diodes oppose, and the net floats.
- A on, B off: A powers B through B's body diode, bypassing B's open switch. B drops ~0.7V and dissipates ~0.39W in its own diode at 0.56A.
- Both on: normal, the 13mΩ channel shunts the diode entirely.

So the partitioning works, but cooperatively. It needs *both* sides of a boundary open. A tile can't unilaterally refuse power from a neighbour that decided to send it.

Two sources at different voltages still can't fight, since that case has both boundary switches open. But the mechanism is "both agreed", not "either one can veto".

I'm not fixing it. True bidirectional blocking needs two FETs back-to-back (common-source, diodes opposing), which is what battery protection and reverse-blocking load switches do.

Here that's 4 more AO4407A (~\$0.40/tile) plus a gate drive referenced to a floating shared source, to defend against a case that only happens if firmware enables a switch toward a differently-powered region. That's a topology bug, not a hardware hazard. Documented rather than designed around.

It does put two requirements on the rest of the design:

- **!firmware-note!** Firmware must turn an edge switch OFF when the neighbour disappears.
    - If an edge is left on after a tile is yanked, plugging a new tile in there is a hard hot-insert: the new tile's PD+ bulk charges through its own body diode with no soft-start in the path, because the sender's ramp finished long ago.
    - The intended sequence (switches default OFF -> detect neighbour on the Rx line -> *then* enable with soft-start) is exactly right. This is the teardown half of it, and it's what makes the [4.7k Rx pull-down](mcu.md#rp2350-e9-and-the-neighbour-detect-pull-downs) load-bearing rather than a nicety.
- The current sense has to be bidirectional. Current through R_sense flows outbound when this tile is sourcing and inbound through the body diode when it's receiving, so a unidirectional sense amp reads zero for half of normal operation. This is now a hard requirement on the still-unpicked amp, not a preference.

### Notes / gotchas

- The real cost is area. SOP-8 is ~5x8mm with pads, x4 = 160mm$^2$, at the board edges where the connectors already live. On a ~10,800mm$^2$ tile that's 1.5%, but it's four chunky parts in the busiest region. This is the one thing that could push back at layout time.
- R_sense stays 25mΩ. I briefly thought it needed re-deriving for the lower current, and it doesn't.
    - Across 0-4A it drops 0-100mV, which into a gain-20 sense amp is 0-2.0V on a 3.3V ADC, reading 1.0V at the 2A target.
    - Keep the $\geq$0.5W rating (2512, or a 0.5W 1206), since it still sees 0.4W at the 4A ceiling.
- Q1 is now the last AO3401A on the board. Moving it too would give one P-FET line at 6x and leave zero $\pm$12V gates anywhere in the design. Against that, AO3401A is Basic, so keeping the line costs nothing in assembly. Leaving Q1 alone unless there's another reason to touch it.
- The `4A per-edge` figure is dead everywhere it appears, since it was never a per-edge number. [chips](../chips.md) and [checklist section 3](../schematic-checklist.md) both still carry it plus the AO3401A x4 assignment, so both need the same edit.
- Still open: the current-sense amplifier. The research specifies R_sense feeding *"an external high-side current-sense amplifier (not specified here)"*, and nothing has ever been picked, or even scored. It's 4x of a part class that isn't in the BOM at all.
    - This can't just be dropped either. The [discrete-over-eFuse decision](../design-choices/power.md#hv-per-side-switches-4-per-tile) was made explicitly accepting *"no automatic hardware OCP; firmware OCP via ADC instead"*, so killing the sense path would take away the argument it won on.
    - This is the last unpicked part in the whole per-side switch block.
- D scored second, and that's worth sitting with. TPS1663 beat the status quo by 107 points. The eFuse was right about the things it was right about, it just costs 15x more than a part that gets most of the way there for 26 cents.

## Backfeed diodes: LM74700-Q1 (D1/D2)

### Goal
One per port, OR'ing each port's raw VBUS onto the shared internal `VBUS` node so two ports at different negotiated voltages can't backfeed each other.

The old goal line said "on the VBUS->PD+ path", which was vague enough to mislead me. As built they sit *upstream* of that path: `VBUS1 →D1→ VBUS ←D2← VBUS2`, and Q2 then takes the merged `VBUS` node to PD+ (checked against the netlist, not the schematic sheet).

That matters because `VBUS` is also U11's VCC, R21's TLV431 bias and Q1's source, so these parts are in circuit from the instant a cable is plugged in at vSafe5V, not just post-negotiation.

Anything replacing them has to work at 5V, and that turned out to be the constraint that eliminated the obvious candidate.

### Math: thermal, as a function of tile count
VF max at 5A is 0.70V. Dissipation scales with how much of the array one cable is feeding:

| Tiles fed | Load @20V | Diode current | VF (approx) | P | Verdict |
| --- | --- | --- | --- | --- | --- |
| 1 | 7W | 0.35A | ~0.45V | 0.16W | fine |
| 4 | 28W | 1.4A | ~0.55V | 0.77W | fine in SMC |
| 8 | 56W | 2.8A | ~0.62V | 1.7W | getting warm |
| max (80% of 5A) | 80W | 4.0A | ~0.65V | 2.6W | too much |
| hardware bound | 100W | 5.0A | ~0.64V | 3.2W | Tj ~190$^\circ$ C, dead |

The footprint as built is `D_SMC`, not SMA. [chips](../chips.md) says SMA, so the doc needs fixing, the board is right. SMC has much lower $\theta$JA, which is what makes the 4-to-8-tile range workable at all.

### Re-select: SS54 → LM74700-Q1

The design policy is what re-opened this, not a new measurement. Firmware limits the estimated budget to 80W, but the hardware is designed to withstand 5A, matching [the 5A bound](../design-choices/pcb-stackup.md#the-5a-bound-is-the-number-that-matters) that already sizes the copper.

That's the right split (firmware owns the budget, hardware owns the ceiling), but it turns the bottom row of the table from a caveat into a hard fail. 3.2W in an SMC at 45$^\circ$ C/W in a 45$^\circ$ C tile lands past 190$^\circ$ C. Destroyed, not derated.

#### Hard gates

Applied before scoring, so most of the market doesn't get a row:

- 5A continuous, not 5A survivable. The policy says withstand, and a dead short downstream is bounded by the source at 5A for as long as the fault persists.
- Operates at 4.5-20V. From the topology note above, these conduct at vSafe5V.
- Rated $\geq$24V. [The HV-path rule](../design-choices/power.md#hv-per-side-switches-4-per-tile): 20V + ~20%, on a hot-unpluggable rail with an inductive cable on it.

#### Brainstorm

| | option | 5A? | $\geq$24V? | $/tile | notes |
| --- | --- | --- | --- | --- | --- |
| A | 2x SS54 paralleled per port | marginal | yes (40V) | ~\$0.20 | same total heat, 2x area, 2x leakage |
| B | TPS2120 power MUX | yes (2 in parallel) | no, 22V | \$2.46-4.92 | gate-eliminated |
| C | LM74700-Q1 + N-FET, x2 | yes | yes (65V) | ~\$3.26 | |
| D | keep SS54, firmware cap only | no | yes | \$0.10 | gate-eliminated by the policy |

B is the one worth writing down, because i had it half-right. TPS2120 is genuinely the right *class* of part, and it has two inputs, so one chip replaces both D1 and D2 as a mux rather than needing one per port.

Paralleling it is also fine in a way paralleling Schottkys isn't: Rds(on) has a positive tempco, so parallel FET paths self-balance. It dies on 22V against the $\geq$24V rule, which is my own rule, and on putting DSBGA-20 chip-scale back into a BOM that [deliberately escaped it](#re-select-max40203--lm66100).

#### The paralleling folklore is right here, but not for the usual reason

The received wisdom ("never parallel Schottkys, they hog") is only half true, and i nearly rejected A for the wrong reason. Hogging runs away when:

$$r_d < |dV_f/dT| \cdot \theta \cdot V_f$$

For SS54 at ~2.5A each: $r_d \approx 55$m$\Omega$, $dV_f/dT \approx -1.3$mV/$^\circ$ C, $V_f \approx 0.6$V.

| $\theta$ per package | threshold | vs r_d = 55mΩ |
| --- | --- | --- |
| 45$^\circ$ C/W (generous pour) | 35mΩ | stable, 1.6x |
| 55$^\circ$ C/W (realistic) | 43mΩ | stable, 1.3x |
| 70$^\circ$ C/W (edge copper, crowded) | 55mΩ | at the boundary |

So it converges, but with 1.3x of margin, in exactly the crowded-copper condition you'd be adding the second diode for. What actually saves it is thermal coupling: both on one shared pour, so a hot one heats its neighbour, which drops the differential loop gain well below the numbers above. That's a placement requirement, not a nicety.

A loses anyway on three things that don't depend on that math:

- It doesn't remove the heat, it splits it. 3.2W is still 3.2W in a closed tile next to 30 ratiometric sensors.
- It doubles the area on a board where [area is the binding constraint](../design-choices/power.md#the-constraint-that-actually-decides-it).
- It doubles the reverse leakage, which is the specific thing flagged in the gotcha below.

#### Result

D1/D2 = LM74700-Q1 + one N-channel FET each.

The package is a commitment, not a preference (see [the second-source correction](#single-source-and-the-fallback-is-a-different-topology)). `DDF` is SOT-23-THIN-8 and `DBV` is SOT-23-6, with a different pin count, pitch and pinout. Pick one at layout time.

| | SS54 (was) | LM74700-Q1 + N-FET |
| --- | --- | --- |
| Range | 40V PIV | 4-60V guaranteed (65V abs max) |
| Drop at 5A | 0.64V | ~65mV (13mΩ, provisional: FET not picked) |
| Dissipation at 5A | 3.2W | 0.33W |
| Reverse leakage | up to 50mA @100$^\circ$ C | FET Idss, $\mu$A |
| Package | SMC | SOT-23-6 or -THIN-8, leaded |
| $/tile (x2 ports) | ~\$0.10 | ~\$3.26 |

Correction: the "3.2V to 65V" I wrote first is the front-page number, not the spec. Section 6.5 guarantees `V(ANODE)` 4V min to 60V max.

65V is absolute max, and 3.2V is an automotive cold-crank ride-through figure backed by exactly one EC row (charge pump still makes $\geq$8V at 3.2V in). POR *rising* is up to 3.9V, so it won't start down there.

This doesn't change the decision: 4.5V vSafe5V clears the 4V floor and 20V is deep inside 60V. But 60V is the number to quote, and the low end has less room than the headline implies (see the gotchas).

It's leaded either way, so this doesn't reopen the chip-scale problem the [LM66100 swap](#re-select-max40203--lm66100) was partly done to close. Same reasoning, one part over.

It also closes the leakage gotcha below, which has been open since the diode was picked. An off N-FET leaks microamps, so "pin the SS54 part number for its reverse leakage" stops being a live item.

This is LM74700, not the `LM74800Q` this page listed at the [LM66100 alternatives](#accepted-risk-595v-on-a-60v-part). LM74800 adds OV/UV protection that duplicates what U11 already does, and the job here is pure reverse blocking.

#### What i'm giving up

- ~\$3.26/tile, up from \$0.10. That sits between the discrete switches (~\$1) and the [TPS1663 eFuse i rejected at \$6](../design-choices/power.md#hv-per-side-switches-4-per-tile). On a 6-tile board that's ~\$20 of a \$250 budget, spent to remove a documented thermal failure.
- Two new BOM lines: the controller plus an N-channel FET. There's no N-FET on this board today (AO3401A and AO4407A are both P-channel), and LM74700 drives N-channel off an internal charge pump. No new footprint though: a 30V N-FET in SOP-8 reuses the land pattern already placed 5x at Q2/Q4-Q7.
- ~+18mm$^2$ of land across both ports vs the two SMCs, but 0.33W instead of 3.2W means it needs essentially no thermal pour while the SS54s need a lot. Net area is a win in practice.

#### Single source, and the fallback is a different topology

1,530 in stock at \$1.53 @10+. At 2 per tile that's 765 tiles, the same shape as [the APH0624 flag](#what-06mm-costs) and [the pogo connectors](../chips.md). That's the third one, and the thread they share is that this isn't only being built by me.

I'm taking it anyway, because it is the best-stocked ideal diode that clears the gates. That's the useful part of the finding: if 1.5k is the ceiling for the whole class, the second source can't be another ideal-diode controller. It has to be a different topology, i.e. back to a Schottky with the current capped.

**!firmware-note!** That means the 80W firmware cap is also the supply-risk escape hatch. If LM74700 evaporates, the fallback build is SS54 plus a firmware cap low enough that the SS54 thermals hold (~2A, the 4-tile row above). Recording that so the cap is understood as load-bearing in two directions, not just one.

Correction: I claimed `LM74700QDBVRQ1` was a free second source. It is not. I assumed DDF was a thin 6-pin variant of DBV, but it's SOT-23-THIN-8, added in datasheet Rev G (Dec 2020). Checked against both mechanical drawings and both Example Board Layouts:

| | DBV0006A | DDF0008A |
| --- | --- | --- |
| Pins | 6 | 8 |
| Lead pitch | 0.95mm | 0.65mm |
| Land pads | 6x 1.1x 0.6 | 8x 1.05x 0.45 |
| Column spacing | 2.6mm | 2.6mm |
| Max height | 1.45mm | 1.1mm |
| MSL | 2 | 1 |
| Pinout | - | different (2x N.C, left column reversed) |

Only the 2.6mm column spacing matches. They are not footprint-compatible in either direction, and not pin-compatible either, so there is no stuffing-level fallback here, unlike APH0630/APH0624. The package choice is locked at layout.

So the single-source exposure is real and unmitigated. That sharpens the point above rather than softening it: the fallback genuinely is a different topology, not a different orderable.

DBV is probably the better pick despite being the older package: 0.95mm pitch is a much easier JLC assembly target than 0.65mm, and it's the longer-established part number. Its stock should be checked separately, since the 1,530 figure was for DDF.

DDF's only wins are 0.35mm of height and MSL-1. On a board where [z is the dimension the case has to swallow](#revisit-height) that isn't nothing, but 0.35mm on a 1.1mm part is not the inductor problem.

### Datasheet refs

TI ZHCSHV4G Rev G (Oct 2017, rev. Dec 2020), `Refrences/datasheets/lm74700-q1.pdf`. Rev G is the one that added the DDF package and "relaxed VCAP specs", so don't size off an older copy.

| | value | ref |
| --- | --- | --- |
| `V(ANODE)` operating | 4V min, 60V max | section 6.5 |
| Abs max ANODE-GND | $\pm$65V | section 6.1 |
| Abs max CATHODE to ANODE | +75V / -5V | section 6.1 |
| Abs max GATE, VCAP to ANODE | -0.3 to 15V | section 6.1 |
| POR rising / falling | $\leq$3.9V / 2.2-3.1V | section 6.5 |
| I(Q) / I(EN) / I(SHDN) | 80$\mu$A typ, 130$\mu$A max / 3$\mu$A / 0.9$\mu$A | section 6.5 |
| Charge pump band, VCAP-ANODE | hunts 12.1-13V, UVLO release 6.6V | section 6.5, 9.3.2 |
| Charge pump at V(ANODE)=3.2V | $\geq$8V | section 6.5 |
| `V(AK REG)` regulation point | 20mV (13-29) | section 6.5 |
| Full-conduction threshold | 50mV (34-57) | section 6.5 |
| Reverse blocking threshold | -11mV typ, -2mV worst | section 6.5 |
| Reverse turn-off delay | 0.45$\mu$s typ, 0.75$\mu$s max | section 6.6 |
| Gate drive source / sink | 11mA / 2.37A | section 6.5 |
| `T(DRV_EN)` = 75$\mu$s + C(VCAP)$\cdot$6.6V/300$\mu$A | ~2.3ms at 0.1$\mu$F | section 9.3.2 Eq.1 |

R$\theta$JA is 189.8$^\circ$ C/W (DBV) / 133.8$^\circ$ C/W (DDF) per section 6.4 and doesn't matter: the controller burns 130$\mu$A x 20V ~2.6mW. All the heat is in the FET.

ORing is a supported configuration, not an off-label use. Section 10.2 and Fig. 10-18 show exactly this topology: two controllers, two N-FETs, cathodes tied to a common output, with measured switchover waveforms at 12V vs 15V (Fig. 10-12 to 10-17). See the gotchas for what it does *not* cover.

### Result / parts (to draw)

Per channel, x2:

| pin | net | note |
| --- | --- | --- |
| ANODE | `VBUS1` / `VBUS2` | FET source. Also the supply pin |
| CATHODE | `VBUS` | FET drain |
| GATE | FET gate | short, fat trace, section 12.1 |
| VCAP | C to ANODE, 0.1$\mu$F | section 10.1.1.2.3. To ANODE, not GND (see gotchas) |
| EN | ANODE | Table 5-1 always-ON. No divider, no pull-up in any app circuit |
| GND | GND | |
| N.C (DDF only) | - | pins 3 and 7 |

| passive | value | ref |
| --- | --- | --- |
| C(VCAP), VCAP->ANODE | 0.1$\mu$F, and $\geq$10x C(ISS) of the FET | section 10.1.1.2.3, 6.3 |
| C(IN), ANODE->GND | 22nF min. Section 11 wants more when the supply is far away (a USB-C cable is metres, so go bigger) | section 6.3, 11 |
| C(OUT) | 100nF min, already covered by PD+ bulk on the shared node | section 10.1.1.2.3 |
| gate resistor | none. Section 12.1 actively discourages added gate impedance | section 12.1 |

That's three passives and a FET per channel. No soft-start network exists on this part (it's not specified anywhere in the datasheet).

#### Picking the N-FET: three gates, and Rds(on) is the last one

The datasheet is prescriptive here, and two of the three gates would have eliminated my first instinct:

1. Vgs rating $\geq$15V. Section 6.3 has an explicit Recommended Operating Conditions row for it, because the charge pump drives 12-13V regardless of input. This is the binding constraint and it kills a lot of small logic-level N-FETs. The alternative is a gate zener (section 10.1.1.2.2), the same crutch [the AO3401A positions](#hv-per-side-switches-picking-the-fet) were criticised for needing.
2. Vth(max) $\leq$2.5V (section 10.1.1.2.2). It's a loop-stability requirement, not efficiency: in regulated conduction the part servos Vgs to hold 20mV across the FET, and a high-Vth FET forces that loop to operate where gm is poor.
3. The Rds(on) window below (section 10.1.1.2.2), and lower is explicitly not better.

$$
\frac{20\,\text{mV}}{I_{\text{nom}}} \leq R_{\text{ds(on)}} \leq \frac{50\,\text{mV}}{I_{\text{nom}}}
$$

> "selecting a MOSFET based on low R_DS(ON) may not be beneficial always. Higher R_DS(ON) will provide increased voltage information to LM74700-Q1's reverse comparator at a lower reverse current."

The third gate is in tension with the 5A bound, and the tension is worth writing down:

| sized against | window | at 5A |
| --- | --- | --- |
| 5A hardware bound | 4-10m$\Omega$ | 0.1-0.25W |
| ~1.4A nominal (the 4-tile row) | 14-36m$\Omega$ | 0.35-0.9W |

The windows don't overlap. Size to the bound and the reverse comparator sees ~11mV at nominal load, so with the -2mV worst-case threshold the trip point wanders over a wide band of reverse current. Size to nominal and you spend a few hundred mW at a 5A ceiling that firmware is capping anyway.

Sizing to nominal is the right call. The 5A case is bounded, brief and already thermally trivial in SOP-8, whereas reverse detection is the function the part exists for and it operates continuously. Target the mid-teens in m$\Omega$, not the lowest Rds(on) on LCSC.

#### Brainstorm: the field is much thinner than the catalogue suggests

There are 105 N-channel parts in SOP-8/SOIC-8 at $\geq$30V on LCSC. Almost all of them fail on something that is not in LCSC's description field, which is where the gates actually bite. Everything below is from the datasheets in `Refrences/datasheets/`:

| | part | LCSC | Vds | Vgs max | Vth max | Rds@10V typ/max | Id | stock | $ | |
| --- | --- | --- | --- | :---: | :---: | --- | --- | --- | --- | --- |
| A | NCE4009S | C189610 | 40V | $\pm$20 | 2.0V | 12.9 / 16m$\Omega$ | 9A, 6.4A @Tc=100$^\circ$ C | 10.9k | 0.141 | passes |
| B | AO4406A | C2944312 | 30V | $\pm$20 | 2.5V | 10 / 13m$\Omega$ | 12A, 8A @70$^\circ$ C | 53.9k | 0.104 | passes |
| C | WSP4882 | C377862 | 30V | $\pm$20 | 2.5V | 20 / 26m$\Omega$ | 8A | 69.4k | 0.112 | dual |
| D | AP3010 | C353073 | 30V | $\pm$20 | 3.0V | 8 / 12m$\Omega$ | 10A | 40.6k | 0.077 | fails Vth |
| E | WSP4606 | C86361 | 30V | $\pm$20 | 2.5V | 18 / 28m$\Omega$ | 7A | 42.2k | 0.142 | fails (N+P) |
| F | AO4606 | C2944311 | 30V | $\pm$20 | 2.5V | 15 / 22m$\Omega$ | 7A | 20.3k | 0.113 | fails (N+P) |

Three things fell out of building that table:

1. I shortlisted AP3010 on LCSC's `1.6V` and the datasheet says `3V max`. That field carries the *typical*. This is [the exact trap the inductor pass documented](#brainstorm) (*"a great way to design in a part with half the saturation current you thought"*), and I walked into it one section later.
2. Everything in the 15-25m$\Omega$ sweet spot is either complementary or dual. E and F are N+P pairs, and C is a dual-N sync-buck part. The singles cluster at 8-13m$\Omega$ because the market optimises for the opposite of what this part wants.
3. Every candidate passed the Vgs $\geq$15V gate at $\pm$20V. The gate I was most worried about turned out not to bind at all in SOP-8: it's a SOT-23 problem, not a SOP-8 one.

C is the interesting near-miss. Two packages, one half of each, is only ~\$0.22/tile and its 20m$\Omega$ gives the best gate overdrive of the lot. It loses on pinout: dual-N SOP-8 is `1=S1, 2=G1, 3=S2, 4=G2, 5/6=D2, 7/8=D1` against the single's `1,2,3=S / 4=G / 5-8=D`. Same land, incompatible assignment, so committing to C turns A and B from stuffing-change fallbacks into a respin.

It also gives the conducting half 1 source pin and 2 drain pins instead of 3 and 4, which is why it's rated 8A where B is 12A in the same package.

#### The number that decided it: the handoff window, not steady state

I first argued this on "loop instability puts noise on VBUS and VBUS is U11's input." That argument is wrong at steady state: post-PD, U11A holds until VBUS falls below 5.640V, and at 20V operation that is a 14V excursion. Nothing the FET does can reach it.

The window that does matter is the handoff itself. VBUS is ~5.7V and the load is MCU + comms only, roughly 150mA. Holding the 20mV regulation point at 150mA needs ~133m$\Omega$ of effective Rds, so the loop has to back the FET a long way off:

| | Rds typ | ratio to 133m$\Omega$ | overdrive | Vgs sits at | worst-case Vth part |
| --- | --- | :---: | --- | --- | --- |
| B AO4406A | 10m$\Omega$ | 13x | 0.86V | ~2.4V | below its own 2.5V Vth max |
| A NCE4009S | 12.9m$\Omega$ | 10x | 1.15V | ~2.7V | 0.7V of overdrive left |
| C WSP4882 | 20m$\Omega$ | 6.7x | 1.7V | ~3.5V | 1.5V |

A wins because its two advantages point the same way: a Vth ceiling 0.5V lower and an Rds 29% higher both raise the overdrive at the one operating point that matters.

This is also why C doesn't earn the respin. A hunting loop is bounded: it can only swing between 0mV (reverse trip) and 50mV (full conduction), so the worst case puts ~50mV of jitter on VBUS. Against U11A's 132mV hysteresis band that cannot cause chatter, and RSS'd with the [$\pm$77mV static budget](#error-budget) it's 92mV, still inside the 140mV margin to vSafe5V. So this is margin erosion, not a functional break, and not worth trading away a drop-in second source for.

#### Result

D1/D2 FET = NCE4009S (C189610), ~\$0.141, SOP-8.

Fallback = AO4406A (C2944312). Pinouts verified identical off both datasheets (`1,2,3=S / 4=G / 5-8=D`), so it is a stuffing change. It trades the overdrive margin back for better thermals (R$\theta$JA 50 vs 62.5$^\circ$ C/W, PD 4.5 vs 2W), 5x the stock and 4 cents. Take it if the bench says the light-load loop is clean.

Both are Extended, so it's one setup fee either way, and neither needs a new footprint: `Package_SO:SOP-8_3.76x4.96mm_P1.27mm` is already placed 5x at Q2/Q4-Q7.

Thermals at the 5A bound, for the record: 16m$\Omega$ max * 25A$^2$ = 0.4W, * 62.5$^\circ$ C/W = 25$^\circ$ C rise. The 40V rating is 2x the rail where the rest of the board runs 30V parts. That's free margin, not a requirement.

### To do
- [ ] Commit to DBV (SOT-23-6) or DDF (SOT-23-THIN-8). Not interchangeable. Leaning DBV on 0.95mm pitch, and check *its* stock, the 1,530 was DDF
- [ ] D1/D2 = LM74700-Q1: replaces SS54, symbol + footprint + Value + LCSC all move together (the BOM pulls Value, same trap as the MAX40203 rename in the LM66100 section)
- [x] ~~Pick the N-FET~~: NCE4009S (C189610), fallback AO4406A (C2944312), footprint `Package_SO:SOP-8_3.76x4.96mm_P1.27mm` (already on the board)
- [ ] N-FET symbol: need a single N-channel with the SOP-8 `1,2,3=S / 4=G / 5-8=D` pinout. Nothing on the board is N-channel yet
- [ ] Set MPN / LCSC / Manufacturer on both new parts. The [parts-without-sourcing count](#carry-forward) moves again
- [ ] `VBUS*` needs a netclass. It is currently on `Default` and therefore invisible to *every* custom rule in `Voided-Oblivion.kicad_dru`, including `sensor lines away from the power rails`, see the gotcha below
- [ ] [layout-checklist](../layout-checklist.md) needs a Kelvin-sense entry for ANODE/CATHODE (see gotchas). 4m$\Omega$ of shared trace is a full regulation setpoint at 5A
- [ ] Bench-test both ports at the same voltage (both 5V, then both 20V). TI characterises ORing only at *unequal* voltages
- [ ] [chips](../chips.md): SS54 line out, two lines in. The stale `SMA` note goes with it
- [ ] [power design-choice](../design-choices/power.md#still-open-parts--details): "backfeed/OR'ing protection on each PD input" can be closed

### Notes / gotchas
- ~~Confirm which SS54 actually ships. [chips](../chips.md) specifies C7420369 for 50$\mu$A reverse leakage over C22452 at 1mA.~~ Closed by the re-select. An off N-FET leaks $\mu$A, so the part-number pinning no longer has anything riding on it.
    - ~~The datasheet the research fetched (MDD, C22452) specs reverse leakage up to 50mA at 100$^\circ$ C.~~
    - ~~Two diodes back-to-back between independently-negotiated ports is exactly where leakage matters, so the part number needs to be pinned, not left as "an SS54".~~
- `VBUS` is electrically continuous with PD+ through Q2's 13m$\Omega$, so it carries both bucks' input ripple return current: ~0.87A RMS at 400kHz from U6 alone at 2A/20V. It is not a quiet DC input and should be treated as PD+ for keepout purposes. How noisy it actually gets is set by the PD+ input caps, which are [the same parts the footprint defect is about](#bulk-caps-and-the-footprint-defect), so fixing those makes VBUS quieter.
- VBUS is also the *measured* quantity for the whole handoff (R30/R31 divider, R21's TLV431 bias, U11's VCC) against a [$\pm$77mV error budget](#error-budget) and a 132mV hysteresis band.
    - The reassuring part is structural: at the 5.7V trip, U6 is firmware-gated off and U5 has barely started, so the noisy phase and the sensitive phase don't overlap.
    - The one thing to scope: U11B enables U5 at 5.667V, *inside* U11A's 5.640/5.772V band, so U5's soft-start and inrush into 44$\mu$F land right in the window where U11A is deciding.
- The silent failure mode is the FET's body-diode orientation, and the datasheet never flags it.
    - I went looking for an LM66100 CE->VOUT-shaped trap and the EN pin isn't it. EN floating is safe: the internal 3$\mu$A sink disables the part, forward current falls back to the body diode and reverse blocking still works (section 9.3.4, 9.4.1). You'd notice it instantly as ~3W of drop at 5A.
    - The real trap is source/drain swapped on the FET. Forward conduction works perfectly, regulation looks correct and every waveform is right, but the body diode now points cathode->anode and conducts reverse current freely. Reverse blocking is completely defeated while the board looks fine on a single port. In a two-port ORing design that is the one failure that matters.
    - Annotate it on the schematic and check it in the netlist. The correct connection is ANODE->source, CATHODE->drain (Table 5-1).
- C(VCAP) references ANODE, not GND (section 10.1.1.2.3). Grounding it is a real error, not a style choice: VCAP-to-ANODE abs max is 15V (section 6.1), so a GND-referenced cap blows through it the moment PD negotiates past 15V, and the part won't work at any voltage anyway.
- Kelvin-sense ANODE and CATHODE to the FET pads.
    - The comparator thresholds are 20mV forward and -11mV reverse (worst case -2mV). At 5A, 4m$\Omega$ of shared trace is 20mV, a whole regulation setpoint of error injected by layout.
    - Section 12.1 says to keep these pins close to the FET's source/drain. On a crowded board that reads as a preference and it isn't. This is the layout mistake most likely to give a board that bench-tests fine and misbehaves loaded.
- Both ports plugged in at once is a safety case, not a throughput case. Each FUSB302 negotiates independently, the higher-voltage port wins the OR, and the other is reverse-blocked. Only one controller conducts, but both still need the full 5A rating, because either could be the one that's plugged in. TI documents and measures this at 12V vs 15V (section 10.2, Fig. 10-12 to 10-17).
- The equal-voltage case is not characterised, and I previously wrote it off as benign.
    - Both ports plugged in and neither negotiated puts them within tens of mV of each other, the same order as the 20mV regulation point and the -11mV (worst case -2mV) reverse threshold. Both controllers may sit in regulated conduction at once, sharing in an undefined ratio, either liable to trip on noise.
    - Section 10.2 covers only *unequal* sources and the failure case. There is no guidance on matched sources, current sharing, or loop interaction.
    - It's probably chatter rather than backfeed, since each channel still blocks true reverse current independently, but it is unvalidated. Bench-test it.
- There's no internal short-circuit protection, and section 11 makes the upstream supply responsible: *"it is necessary to use a power supply having over load and short circuit protection."*
    - This is an ideal-diode controller, not an eFuse: no current limit, no timer, no SOA management.
    - It's satisfied here by the USB-C source's own OCP, which is the same argument [the per-edge OCP re-decision](../design-choices/power.md#re-decision-does-this-need-per-edge-ocp-at-all) already leans on.
- Live-connector insertion is not validated by this datasheet.
    - The transient coverage is ISO 7637-2 / ISO 16750-2 automotive pulses (section 10.1.1.3): load dump, jump start, -150V pulse 1. None of those is a USB-C hot-plug.
    - Nothing here says the part is qualified for repeated live insertion, which is its primary duty on this board. That's not a reason to reject it, but it's an untested axis, and the automotive TVS work in section 10.1.1.4 does not transfer.
- Two abs-max corners the application actually touches. CATHODE-to-ANODE is +75V but only -5V (section 6.1).
    - Hot-plugging a 20V source onto a discharged `VBUS` puts ANODE ~20V above CATHODE, past that rating. In practice it's clamped by the FET body diode conducting at ~0.7V, so the excursion is brief, but the margin comes from the body diode rather than the spec.
    - It's the same situation whenever one port is live at 20V and the other is plugged in cold.
- All inrush goes through the body diode. `T(DRV_EN)` is 75$\mu$s + C(VCAP)$\cdot$6.6V/300$\mu$A, ~2.3ms at 0.1$\mu$F (section 9.3.2 Eq.1), during which the FET is off. Check the chosen FET's repetitive pulsed body-diode rating against worst-case inrush into the shared node.
- The 4V EC floor has less room than it looks. vSafe5V is spec'd down to 4.5V at the port, and IR drop through cable, connector and the FET at 5A eats into that before it reaches the ANODE pin. Section 6.5 guarantees operation from 4V. Check the VBUS budget at the pin, not at the connector.
- The file `Refrences/datasheets/SS54-schottky.pdf` is not an SS54 datasheet. It's a 1N5817-1N5819 (1A axial). A correct one was fetched as `ss54-schottky-actual-mdd.pdf`, so don't size anything off the old file. Both are now historical.

## Bulk caps and the footprint defect

Fix before ordering. Five capacitors on the board are assigned values that don't exist in the footprint they were given, and several more can't be bought at the voltage their net sees.

| Ref | Value | Footprint | Net | Problem |
| --- | --- | --- | --- | --- |
| C28, C29 | 22$\mu$F | 0402 | +5VA | 22$\mu$F doesn't exist in 0402 |
| C34, C35 | 22$\mu$F | 0402 | +5VP | 22$\mu$F doesn't exist in 0402 |
| ~~C41~~ | ~~100$\mu$F~~ 1$\mu$F | 0402 | ~~BS+~~ +5VA | resolved, repurposed as U9's input cap |
| C26, C31 | 10$\mu$F | 0402 | PD+ (to 20V) | 10$\mu$F in 0402 is only made at $\leq$6.3V |
| C24 | ~~10$\mu$F~~ 1$\mu$F | 0402 | BS+ (~5.7V) | fine: 1$\mu$F 0402 at 16V+ is easy. The 10$\mu$F concern was a doc error |
| C40 | 10$\mu$F | 0402 | +3V3 | 6.3V part is OK here |

C26 and C31 are the serious pair, sitting directly on a 20V rail, where a 6.3V-rated part is a failure, not a derating question.

This is bigger than the "cap voltage-derating pass" that's been open in the [build log](../build-log.md) since session 4. Derating assumed the parts exist and only lose capacitance under bias, and they don't exist.

What it needs:
- PD+ rail (C25, C26, C31, C32): 25V minimum, 50V preferred. At 20V bias a 25V X7R is at 80% of its rating and deep into the steep part of its derating curve, while a 50V part at 40% is barely bending. 0805 or 1206. The 0.1$\mu$F HF parts can stay 0402 if they're rated right.
- Buck outputs (C28/C29, C34/C35): 44$\mu$F total each is the right number (TI's own Table 7-2 value). Do it as 2x22$\mu$F in 0805/1206 at 16-25V, and check the actual part's DC-bias curve (you can easily lose half the nominal at 5V bias in a small case).
- ~~C41 100$\mu$F on BS+: needs 1206 minimum, or a polymer/tantalum.~~ Resolved, C41 is 1$\mu$F on +5VA. The defect list is now 4 parts, all 22$\mu$F (C28/C29/C34/C35).
- ~~C24 10$\mu$F on BS+: 0603/0805 at 16V.~~ Moot, C24 is 1$\mu$F as-built.

Everything at 100nF and below is fine in 0402 as long as the parts on PD+ are rated $\geq$25V.

Back to [schematic-design index](index.md) · [checklist](../schematic-checklist.md) · [research](../research/README.md)
