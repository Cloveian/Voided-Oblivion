# Comms & USB: schematic-design calcs

datasheet math for the USB front-end and the inter-tile / submodule links. parts from [chips](../chips.md); behaviour from [comms design-choice](../design-choices/comms.md); the PD/CC re-decision is in [comms revisit](../design-choices/comms.md#revisit-pdcc-architecture-the-cc-mux-doesnt-survive-cold-start).

values here are **as-built**, with the derivation. where the independent [datasheet research](../research/README.md) disagrees, both are shown and resolved.

per-section skeleton: Goal -> Datasheet refs -> Math -> Result -> Notes/gotchas.

## Contents
- [USB-C receptacles (USB1/USB2)](#usb-c-receptacles-usb1usb2)
- [Cold start: where Rd actually comes from](#cold-start-where-rd-actually-comes-from)
- [Attach inrush: the 10µF problem](#attach-inrush-the-10µf-problem)
- [USB-PD PHY: FUSB302BMPX (PD1/PD2)](#usb-pd-phy-fusb302bmpx-pd1pd2)
- [USB data mux: TS3USB30ERSWR (U2)](#usb-data-mux-ts3usb30erswr-u2)
- [SEL detect: which port wins](#sel-detect-which-port-wins)
- [ESD](#esd)
- [Inter-tile UART lines](#inter-tile-uart-lines)
- [Submodule corner UART lines](#submodule-corner-uart-lines)

## USB-C receptacles (USB1/USB2)

### Goal
two sink-only receptacles per tile, both orientation-independent, both able to negotiate full PD. USB 2.0 full-speed only. no SuperSpeed, no alt mode.

### Result / as-built pin treatment
| Contact | As-built | Verdict |
| --- | --- | --- |
| A4, A9, B4, B9 (VBUS x4) | all bussed to one node per port | yes (Table 3-4 Note 2 requires it at 5A) |
| A1, A12, B1, B12 (GND x4) | all to GND | yes |
| A5 / B5 (CC1 / CC2) | direct to the port's own FUSB302 | yes (see cold-start below) |
| A6, B6 (Dp1, Dp2) | **shorted together**, then to the mux | yes (spec-sanctioned) |
| A7, B7 (Dn1, Dn2) | **shorted together**, then to the mux | yes |
| A8, B8 (SBU1/2) | open | yes (correct with no alt mode) |
| A2/A3/B2/B3, A10/A11/B10/B11 (TX/RX) | open | yes (correct for USB 2.0 only) |
| SH (shield) | direct to GND | acceptable; see note |

shorting Dp1<->Dp2 and Dn1<->Dn2 at the receptacle is the spec's own answer to orientation independence for a USB 2.0 device (Table 3-4 Note 1), and it just keeps the stub short.

so no active part is needed. either plug orientation works on data.

and i care about that more than it probably looks like i should. the next section is why.

### Notes / gotchas
- shield straight to GND is just the simple option. and its fine for a wired desk device. the alternative (resistor + cap bleed to GND) buys EMI/ground-loop flexibility that a single-ended, bus-powered board doesnt obviously need. so i'm just leaving it rn. ╮(─ω─)╭

## Cold start: where Rd actually comes from

this is the thing that killed the CC-mux, so here is exactly what i'm leaning on to make the current design work.

there are no external 5.1kΩ Rd resistors on this board. and none are needed.

the FUSB302B provides Rd from on-die circuitry, and it does so *before VDD exists*:

- the datasheet specifies **`VUFPDB` $\leq$ 2.18V max**: "SNK Pull-down Voltage in Dead Battery under all Pull-up SRC Loads" (CC Switches table, p.15).
- thats a *clamped voltage* spec, deliberately separate from the precision resistance.
- footnote 5 on the same table: **"RDEVICE minimum and maximum specifications are only guaranteed when power is applied."**
- so the datasheet is explicit about separating "the precise 4.6-5.6kΩ you get once powered" from "what CC does with zero power".
- `Switches0` (0x02) **resets to 0x03 = PDWN1=PDWN2=1** (Table 6, p.21). both pull-downs are on by hardware reset default, before firmware writes a single I$^2$C byte, so there's no race where firmware has to be fast enough. that was the bit i was actualy worried about.
- USB Type-C section 4.8.5 sanctions exactly this shape of circuit: a clamp is all a source needs to recognise a sink and apply VBUS.

two consequences:

1. 2.18V clamped ~ the $\pm$20% Rd row in Table 4-25, which the spec says is good for attach detection. reading the source's current advertisement wants the guaranteed resistance.
    - once VDD is up, `RDEVICE` is 4.6-5.6kΩ = 5.1k $\pm$10%, which *is* guaranteed for advertisement detection.
    - so unpowered -> the source turns VBUS on, and powered -> full 1.5A/3.0A advertisement reading works. correct behaviour in both states.
2. [checklist section 6](../schematic-checklist.md) still says "Rd pull-downs on the RP2350B side". thats left over from the CC-mux design. its just wrong now. adding external Rd in parallel with the PHY's own would put ~2.5kΩ on CC and break the advertisement thresholds. **dont add them.**

> **!firmware-note!** ~~**CC1/CC2 are crossed between each PHY and its connector**: PD1 CC1 lands on USB1's CC2 and vice versa, consistently on both ports. For a USB-2.0-only sink this is harmless: both pins carry Rd, D$\pm$ are position-shorted so data doesn't care, and there's no VCONN or alt-mode lane to steer. The only effect is that the orientation bit firmware reads is inverted from physical reality. **Firmware must not use that bit for anything physical**, and if VCONN is ever enabled it would land on the wrong pin. Worth a comment on the schematic so it reads as deliberate rather than as a mistake.~~
>
> CC1/CC2 are straight. it was fixed in the schematic, so the orientation bit reads true and firmware can just use it.

## Attach inrush: the 10µF problem

USB Type-C Table 4-3 caps a sink at 10$\mu$F between VBUS and GND at the receptacle before attach.

the point is that a source applying default 5V/500mA into a big discharged bulk sees an inrush it may read as a fault.

as-built, the tile presents way more than that.

Q1 (VBUS->BS+) is *default ON*, which is deliberate and necessary: its what lets a cold tile get its first 5V in the first place.

but it means everything on BS+ is presented to the connector as soon as Q1's Vgs passes threshold partway up the VBUS ramp:

| | |
| --- | --- |
| C24, LDO Cin | 10$\mu$F |
| C41, bulk | 100$\mu$F |
| presented through Q1 | 110$\mu$F against a 10$\mu$F spec ceiling, 11x over |

welp. (╥﹏╥)

PD+ bulk (C26, C31, 10$\mu$F each) is *not* part of this, cuz Q2 is default OFF. that part of the design is right.

rough inrush with Q1's existing Miller soft-start (C45 1nF against R35 1MΩ, $\tau$ ~ 1ms):

$$
I = C\frac{dV}{dt} = \frac{110\,\mu\text{F} \cdot 5\,\text{V}}{1\,\text{ms}} = 550\,\text{mA}
$$

so thats over the 500mA a source supplies by default before any negotiation, on a rail that also has to boot the MCU.

this is the "droop/renegotiate loop" risk that was flagged as a to-do in [implementation](implementation.md#to-do-real-but-not-showstoppers) and only partly closed by adding C45.

> **RESOLVED.** C41 was repurposed instead of deleted. its now **1$\mu$F on `+5VA`**, serving as U9's input cap.
>
> BS+ attach capacitance is now **C24 1$\mu$F + C76 1$\mu$F ~ 2$\mu$F**, comfortably under the 10$\mu$F ceiling instead of 11x over it. one refdes, two problems fixed!!

the cheap fix i had written down was just deleting C41.

its 100$\mu$F of bulk on BS+ (with no derivation behind it), and the LDO's own datasheet asks for **Cin = 10$\mu$F**, which C24 already provides.

dropping C41 takes attach capacitance from 110$\mu$F to 10$\mu$F, landing exactly on the spec ceiling, and it kills the [100µF-in-an-0402 footprint error](power.md#bulk-caps-and-the-footprint-defect) at the same time.

one deletion, two problems.

if bulk on BS+ turns out to be genuinely wanted later (like to ride out the handoff), it belongs **behind** something thats not presented at attach.

putting it straight across VBUS through a default-ON FET is what made me write this section.

## USB-PD PHY: FUSB302BMPX (PD1/PD2)

### Goal
one PHY per receptacle so either port can negotiate independently in any rotation. sink-only. the MCU runs the PD state machine over I$^2$C.

### Datasheet refs
onsemi FUSB302B.

- I$^2$C address **0x22** (7-bit), fixed by part number
- VDD abs max 6.0V. **CC abs max 6.0V.**
- VBUS pin abs max 28V, **recommended max 21V**
- I$^2$C Fast Mode Plus to 1MHz, Cb $\leq$ 550pF
- Table 31 recommends RPU 4.7kΩ, RPU_INT 1.0kΩ min / 4.7kΩ typ

### Result / as-built
| Item | As-built | Verdict |
| --- | --- | --- |
| VDD | +3V3, C42/C43 0.1$\mu$F | yes |
| I$^2$C | separate buses: PD1->GPIO20/21, PD2->GPIO30/31 | yes (no address collision, both plain BMPX) |
| I$^2$C pull-ups | R42/R43, R40/R41 = **4.7kΩ to +3V3** | yes (matches RPU typ) |
| INT_N pull-ups | R44/R45 = **100kΩ to +3V3** | ⚠ see below |
| VBUS sense | each PHY to its **own port's raw pre-Schottky VBUS** | yes (correct, verified on the netlist) |
| CC1/CC2 | direct to the port's connector, **straight** | yes |
| VCONN | both pins tied to **+3V3** | ⚠ see below |

### Notes / gotchas
- INT_N pull-up at 100kΩ is like 21x the datasheet typical (Table 31: 1.0kΩ min, 4.7kΩ typ). ngl thats just me picking a pull-up and not reading the table.
- it'll work tho. INT_N is an interrupt line with no bus timing on it.
- but 100kΩ against pin and trace capacitance gives slow rising edges and more noise pickup on a line that sits right next to switching converters. so ima drop it to 4.7kΩ-10kΩ. cheap change, no downside.
- **!firmware-note!** VCONN tied to +3V3 contradicts [chips](../chips.md), which says "VCONN NC (sink)".
- as-built is harmless: VCONN's recommended range is 2.7-5.5V so 3.3V is legal as a supply input. and cuz this is sink-only, firmware never enables the internal VCONN switch.
- but the doc and the board have to agree, and a standing firmware rule falls out of it: *never enable the VCONN switch*.
- it would drive 3.3V onto a CC pin. the 6V abs max covers that fine. its just a weird thing for an e-marked cable to read as VCONN.
- no OVP on the VBUS sense pin. the datasheet describes this pin as "expected to be an OVP protected input".
- as-built it connects straight to the raw port VBUS, which reaches 20V against a **21V recommended max**. thats like 1V of margin (abs max is 28V).
- a 20V contract with any overshoot during transition eats that. so it wants either a small series resistor + clamp, or ima just write it down as an accepted risk rn. i dont love it.
- CC has 6.0V abs max and a cable can put VCONN (5.5V max) on the unused CC pin, so like 0.5V of margin with nothing on the net at all.
- the old [checklist](../schematic-checklist.md) plan for "100Ω series on CC" would help here without disturbing Rd (100Ω against 5.1kΩ is a 2% perturbation, inside the $\pm$10% window). ima add it, cuz the CC pins are ofc the most exposed nets on the board.
- the datasheet contradicts itself on the I$^2$C pull-up rail: Table 31 says VPU 1.62-1.98V, but Note 6 (p.17) says "between 1.71V and VDD". pulling to 3.3V = VDD is just legal under Note 6.
- so idk which of those two is the real spec. i couldent work it out from the datasheet either. as-built is fine. noting it cuz a future reader will find the Table 31 range and worry. i did.

## USB data mux: TS3USB30ERSWR (U2)

### Goal
switch D+/D- between the two receptacles and the MCU's single USB port. CC does **not** go through here.

### Datasheet refs
TI TS3USB30E.

- VCC abs max 7V, recommended 3.0-4.3V.
- control inputs (S, OE) abs max **7V**, fixed regardless of VCC
- RON 10Ω max, Cio(ON) 7.5pF, bandwidth 1400MHz
- ESD: **JEDEC HBM/CDM only**, and no IEC 61000-4-2 rating anywhere.
- latch-up "exceeds 100mA per JESD 78 Class II": **"Except OE and S inputs."**

### Result / as-built
VCC = **+3V3** (C40 10$\mu$F, C115 100nF), OE tied low through R17 0Ω (always enabled), S driven from `USB SEL` through R14 0Ω with R39 100kΩ pull-down.

+3V3 is the only rail i have thats in range, and thats what VCC is on. the board has it right.

the recommended range is 3.0-4.3V: BS+ and +5VP at 5V are over it, and PD+ at 9-20V would just kill the part outright (7V abs max).

and +3V3 is the rail that doesnt move during PD transitions.

that matters cuz Type-C allows VBUS transitions to take up to 650ms, and a mux riding a rail that follows PD's state machine would glitch the data bus mid-negotiation.

bandwidth is a non-issue tho: ~1.4GHz characterised against full-speed USB at 12Mbit/s, roughly 100x more than i need lol.

## SEL detect: which port wins

### Goal
pick which receptacle's D$\pm$ reaches the MCU, in hardware, with no firmware involvement.

### Result / as-built
```
USB1 raw VBUS --R37 10k--> USB SEL --R14 0R--> U2 pin 10 (S)
 |
 D3 BZV55B3V3 (3.3V zener) to GND
 C39 100nF to GND
 R39 100k pull-down
```
S low = port 2, S high = port 1. so port 1 wins when both are plugged in, and port 2 is the default with nothing attached.

> ⚠ **Corrected 2026-08-20.** this section used to say "USB2 raw VBUS -> R37" and "port 2 wins", and the board was wired that way, which was **backwards**. (,,¬⤙¬,,)
>
> the mux's channels are physically D1$\pm$ = USB2, D2$\pm$ = USB1, and the truth table is S=L -> D1, S=H -> D2.
>
> so sensing VBUS2 selected whichever port *didn't* have the cable in every single-cable case, and the keyboard could never enumerate on one cable.
>
> which is, like, the actualy normal way to plug a keyboard in.
>
> so i had it wrong in here and wrong on the board at the same time. which is the most annoying way to be wrong.
>
> the 08-08 review verified the S-network levels, called it "a clean hardware port arbiter", and never checked the channel map. the 08-18 review caught it.
>
> the fix was just one net. R37's sense moved to **VBUS1**.
>
> and the cost is the priority flip: port 1 wins when both are plugged. if both-plugged behaviour ever surprises anyone, this is why.
>
> firmware note: there is no readback on `USB SEL`, so master election infers the active port from FUSB302 status.

### Notes / gotchas
- ✅ **Fixed on the board**: D3 is a BZV55B**3V3** now (verified in the 08-18 review), exactly the cheap fix below. Old text kept for the record:
- ⚠ the clamp voltage is just wrong for the rail the mux runs on. welp.
 - D3 clamps `USB SEL` at ~5.1V, which is safely under the 7V absolute max tho.
 - but the mux's VCC is 3.3V, and the datasheet's recommended VIH range is **1.3V to VCC**. driving S to 5.1V puts it ~1.8V above VCC, forward-biasing the input's clamp structure into the supply.
 - and the latch-up guarantee **explicitly excludes S and OE**, so this is precisely the pin where exceeding VCC isn't covered by anything.
 - fix (cheap): change D3 to a ~3.0-3.3V zener (like a BZX84C3V3), so the clamp lands inside the recommended input range instead of above it. R37's 10kΩ already limits the current. so nothing else changes.
 - the intent behind the 5.1V part was sound. the comment on the sheet says "don't fry the SEL pin on the usb mux", and it does prevent the 20V case.
 - it just doesnt go far enough: the ceiling that matters is VCC, and 7V is the one i aimed at.
- with R37 10kΩ into R39 100kΩ, an unclamped divider would sit at VBUS x 100/110 = 0.91 x VBUS, so 4.5V at a 5V VBUS and 18V at 20V. the zener is acctualy doing real work.
- an alternative fix is re-proportioning R37/R39 to divide down to ~3V and keep the zener as backstop.

## ESD

as-built there is no external ESD protection on the USB data lines, and the TPD2E2U06 in [checklist section 1](../schematic-checklist.md) isnt placed rn.

the mux's built-in protection is **component-level only** (JEDEC HBM/CDM). the datasheet carries no IEC 61000-4-2 rating at all (the system-level test that describes a human touching a connector).

and this is a keyboard. people are going to touch the connector.

TI's own USB ESD app note recommends $\geq$8kV contact / 15kV air for USB 2.0 D$\pm$.

verdict: the external array earns its place. so ima add it.

TPD2E2U06 gives 25kV/30kV at 1.5pF per channel, which is negligible against full-speed USB.

one per receptacle, placed between the connector and the mux (as close to the connector as routing allows).

## Inter-tile UART lines

4 sides x Tx/Rx, all on PIO (the 9.375 Mbaud link rate is in [firmware](../firmware/intertile-comms.md#baud-rate)). The Top+Left / Bottom+Right [rotation pairing](../design-choices/comms.md#which-sides-get-the-hardware-uarts) this section was written around is superseded, see below.

- **Rx pull-down per side** for neighbour detection: a side with no neighbour reads low, a side with one is driven high by the neighbour's Tx.
- ~~**Check this against the RP2350 errata before committing.**~~ **checked: it bites, and hard.**
 - RP2350-E9 is an active ~120$\mu$A *source* that parks a floating input at 2.2V, so every empty edge reads as a phantom neighbour. (;ﾟﾛﾟﾉ)
 - so it has to be external, and its **4.7kΩ**. the datasheet draws its boundary at 8.2k, and thats the value going on the board rn. full working in [mcu](mcu.md#rp2350-e9-and-the-neighbour-detect-pull-downs).
- idk what the impedance of a pogo/spring-finger contact even is, so series termination on the Tx side earns its pads at 4 Mbaud, and ima fit the footprint and populate 0Ω per the project's jumper convention, then swap to 22-33Ω if the prototype rings.

### ~~which function number~~: superseded, inter-tile is all-PIO now

i checked the Bank 0 function table (Table 3) cuz on RP2040 the pattern is `base+0 = TX, +1 = RX, +2 = CTS, +3 = RTS`, and i tryed carrying that straight over.

which would have made GPIO6/7 a CTS/RTS pair and broken the pairing on Bottom+Right.

RP2350 adds an F11 column that puts UART TX/RX back onto the CTS/RTS pins, so all four pairs were genuinely hardware-UART-capable.

just with **Right on F11** where the other three are F2 (a real firmware gotcha).

> all of that is now moot.
>
> the [PIO/SM reallocation](../design-choices/comms.md#revisit-the-piosm-allocation-was-built-on-a-wrong-assumption) moved both hardware UARTs to submodule corners, so all four inter-tile sides run on PIO, and PIO functions (F6/F7/F8) are uniform across every GPIO.
>
> and nothing in the design uses F11. keeping the table below cuz the finding is still true of the silicon.

| side | pins | UART | function |
| --- | --- | --- | --- |
| Top | GPIO4 / 5 | UART1 TX/RX | F2 |
| Left | GPIO16 / 17 | UART0 TX/RX | F2 |
| Bottom | GPIO12 / 13 | UART0 TX/RX | F2 |
| Right | GPIO6 / 7 | UART1 TX/RX | **F11** |

### ~~why the pairing is 2+2, and *these* 2+2~~: superseded

> the pairing no longer exists.
>
> with all four inter-tile sides on PIO they're identical: there's no hardware UART to assign, so no pairing to get right.
>
> kept cuz the *reasoning* is the interesting part, and i'd just re-derive old decitions from scratch otherwise.

the *reason* is already settled over in [design-choices](../design-choices/comms.md#which-sides-get-the-hardware-uarts): the hardware UARTs cover 2 of 4 sides, and the primary relay direction changes with how the tiles are arranged.

so firmware picks the most important sides at runtime based on the tile configuration. thats what won the table (286 vs 220/213).

what's *not* recorded there is the pin-level half, which specific 2+2 actually delivers that, cuz not every 2+2 does.

each hardware UART is a **2-way selector**, and the pairing deliberately puts **opposing sides on different UARTs**:

| | UART0 picks | UART1 picks |
| --- | --- | --- |
| | **Top** or **Left** | **Bottom** or **Right** |

so Left and Right sit on *different* UARTs, and Top and Bottom sit on *different* UARTs.

thats what makes the [firmware-assigned decision](../design-choices/comms.md#which-sides-get-the-hardware-uarts) actually pay off in both configs:

- portrait / horizontal row: Left+Right are the connected sides. Left takes UART0, Right takes UART1. both traffic-carrying sides are on hardware.
- landscape / stack: Top+Bottom are connected. Top takes UART0, Bottom takes UART1. both on hardware.

either way the two sides that carry real traffic get the two hardware UARTs, and the two sides with no neighbour fall to PIO SMs where they cost nothing.

thats the "firmware picks the important sides" decision actually being buildable.

the runtime choice only has something to choose from cuz the pins were paired this way.

a 1+3 split would break this, which is why it isn't one.

pin UART0 to Top and let UART1 choose among Bottom/Left/Right, and a horizontal row suddenly needs Left *and* Right out of the same UART.

so one of the two active sides just drops to PIO.

the count is the same (2 hardware, 2 PIO) but it lands on the wrong sides.

so it has to be 2+2 across the opposing axes.

## Submodule corner UART lines

4 corners x Tx/Rx on GPIO22-29 (2 on hardware UART, 2 on PIO), 5V + GND per corner from the gated buck, ~300mA/port budget.

- corner power comes off **+5VP** via a **group load switch** (AP2171WG-7, 1A), so firmware can shed submodules without touching RGB.
 - the switch is *downstream* of +5VP. so all it can do is remove power. submodules still die when the big buck is gated tho.
 - and the only lever i have on RGB is the SK9822's hardware global brightness.
- ~~Same disconnect detection as the inter-tile Rx idle/pull-down trick.~~ only works for modules that have an MCU. the Rx-idle trick needs the far end to drive Tx, and a dumb module never drives anything so it just reads as absent forever.
 - ngl i assumed that trick would carry over to the corners. detection is just the ID pin now: a divider between the tile's +3V3 pull-up and a resistor in the module (read on an ADC).
 - and it does two thigns at once. it identifies the module class, and it works **with the corner rail switched off**, so firmware can read what's plugged in before deciding to power it. see [submodules](../design-choices/submodules.md#the-gap-isnt-pin-count-its-detection).
- connector is 5-pin now: `ID GND 5V Rx Tx` clockwise. a module with no MCU just gets Tx/Rx reconfigured as plain GPIO.
- nothing here constrains the electrical design any further until the physical connector is picked: the 4-signal contract is fixed either way.

Back to [schematic-design index](index.md) · [checklist](../schematic-checklist.md) · [research](../research/README.md)
