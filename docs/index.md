# Voided Oblivion

An infinitely\* tileable analog hall-effect keyboard. 5x6 ortholinear tiles that snap together edge to edge in any\*\* arrangement, two tiles for a 60%, three for an 80%, four for full size.

Each tile is a complete unit with its own RP2350B, dual USB-C PD ports, and power system.

Designed by **Clover**

![Voided Oblivion, top](media/rev-1-top.png)
![Voided Oblivion, bottom](media/rev-1-bottom.png)
![Two tiles joined as a 60%, with RGB on](media/60-percent-built.webp)

<video controls width="360" src="media/demo.mp4"></video>


`Built and working`{.status .settled}

> **I DO NOT RECOMMEND BUILDING THIS.** i am planning on making a *way* cheaper and better revision 2 soon.

<sub>* not actually infinite but like way more than reasonable.</sub>

<sub>** in a grid, and not 6x5 to 5x6, individual tiles need to be the same orientation (portrait or landscape; they can be rotated 180$^\circ$ tho)</sub>

## At a glance

|                 |                                                                                                   |
| --------------- | ------------------------------------------------------------------------------------------------- |
| **Board**       | 4-layer, ~425 components, 242 nets                                                                |
| **MCU**         | RP2350B                                                                                           |
| **Dual USB**    | 2 USB-C ports for ease of use when rotating the module(s) 90$^\circ$                                     |
| **Power**       | FUSB302 PD port(s), TPS54302 bucks, comparator-based VBUS->PD/BS handoff                           |
| **Sensing**     | Analog hall effect, 74HC4067 muxes into the ADC, 30 keys/tile                                     |
| **Performance** | 1000 Hz polling, sub-1 ms latency, rapid trigger (in theory, if firmware is good at firmware-ing) |
| **Submodules**  | designed but never built, the corner headers are on the board with nothing fitted (the intertile magnets took the room) |
| **Time**        | ~239 hours spent on this project                                                                  |

## How to use it

1. flash every tile. grab a `.uf2` from the [firmware release](https://github.com/Cloveian/Voided-Oblivion-fw/releases/latest) (`vo-fw-0.1.0-keyboard.uf2` is the plain keyboard, the other one has the debug console and bench stuff in it too), hold BOOTSEL (SW1) while plugging the tile in, and drag the file onto the `RP2350` drive that shows up. after that [`update.py`](https://github.com/Cloveian/Voided-Oblivion-fw#update) updates the whole grid through whichever tile is plugged in, no more button holding.
2. stick the tiles together. the magnets in the chassis hold them edge to edge and the pogo pins carry power and data across the joint. two tiles is a 60%.
3. plug any one tile into your pc (any usb-c port on any tile) and it shows up as `Voided Oblivion`. the other tiles get power and talk through the joints. the keymap is the 12x5 one from [layouts](media/layouts/60-percent.png), and which way is "up" depends on which side the cable comes out of.
4. any usb-c pd charger works, the firmware just never asks for more than 9V (i fitted a 10V cap where a 50V one should go, see the [build log](build-log.md#2026-12-05-the-one-footprint-mismatch)). one gotcha, if a charger is in port 1 the pc has to be in port 1 too, the data mux follows VBUS there.

## The parts i find most interesting/difficult

### Stupid people ~~proofing~~ resistant-ing

*so* many things would have been so much easier if i were just designing this for myself, but i'm not.

i had to think of random scenarios like *'what if someone plugs both USBs in at the same time?'*, i had to add protection circuits for that.

'what if someone wanted to put 64 of them together?' (ok that one i would do if i had that many >w<) and minimizing the damage that a short between the outer pogo pins can do, and several other random things that i would just think 'i wont do that' 

### Power system

this project uses USB power delivery for 2 main reasons. non PD is not enough power for more than like 1 tile (with rgb) and with PD i can run a higher voltage across the whole network without worrying about voltage drop.

But PD comes with its problems, the switch from 5v to higher voltages, i designed a comparator based system so all the power routing would happen with hardware so a firmware mistake ~~wouldn't~~ couldn't fry anything.
-> [power](schematic-design/power.md)

### Everything budgeted onto one MCU

44 of 48 GPIO, 6 of 8 ADC channels, 12 of 12 PIO state machines. The interesting thing is that PIO uart is faster than hardware uart.
-> [pin budget](design-choices/pin-budget.md)

## How to read this documentation

These are working engineering documents, they were written during the design process (how it should be), and i keep incorrect reasoning/assumptions to remember *why* something changed

A example of this is, a review pass caught the bootstrap rail collapsing at PD handoff; the fix was leaving the buck permanently enabled and tied to VBUS instead of the PD rail (not always powered, only when above 5v)

The original wrong reasoning is still on the power page, as it helps me not make the same mistake again if i drop the project for a while

- What got designed: [chip list](chips.md) · [schematic calcs](schematic-design/index.md) · [layout checklist](layout-checklist.md)
- Why the chosen features:  [design decisions](design-choices/index.md) · [goals and constraints](goals.md)
- What runs on it: [firmware](firmware/index.md) · [pin map](firmware/pin-map.md) · [truth table](firmware/truth-table.md) · [the firmware repo](https://github.com/Cloveian/Voided-Oblivion-fw)
- What it took: [journal](journal.md) · [costs](costs.md) · [time log](time-log.md) · [BOM](https://github.com/Cloveian/Voided-Oblivion/blob/main/BOM.csv)
