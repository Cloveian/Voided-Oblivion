# Problems With Voided Oblivion Rev 1 


## Problems
### Big
- Price
- Labor
- Submodules blocked
- power and data not working in every port configuration (power in port 1 data in port 2)

### Medium
- No RGB without PD
- max of 9v input
- RGB makes the tiles warm
- Intertile connections don't line it up super well every time (magnets)
- Not all the switches are the same and some have to be special printed to fit the components (and all of them had to be 3mm instead of 4mm magnets)
- the "big buck" whines in certain circumstances

### Small(er)
- not as thin as i would like
- switches not the most consistent (in feel)
- missing silkscreen labels

## Ideas on how to fix those problems

### Mechanical design before the order

rev 1's board got ordered in september, and i only started on the chassis and switches in november. so by the time i found out what the board needed, it was already made. honestly i was just procrastinating on it cuz i didnt want to do it. welp. lesson learned (╥﹏╥)

that one thing caused most of this list. the magnets ended up where the submodule sockets go. some switches hit parts and needed cuts. the magnets had to be 3mm, the 4mm ones hit the pogo housings. and the height just came out however it came out.

so this time the mechanical design happens first. export the board from KiCad and check it in the chassis generator (it already renders all 30 switches). then print a fake board with the outline and the tall parts, and test fit the chassis, switches and magnets on it before ordering anything.

the wall around the pogo pins (see the PD gates) can get designed then too, and it could help line the tiles up.

### Price

there aren't many places the cost can be cut a lot, but there are lots of places it can be cut a little. one tile is ~\$40.80 in parts plus \$6.34 of PCB, so ~\$47. worked out from `BOM.csv` but that is really the 'bulk' cost

| Group                               | Per tile | Share |
| ----------------------------------- | -------: | ----: |
| Edge pogo connectors                |  \$12.34 |   30% |
| Power/PD path                       |  ~\$8.40 |   21% |
| Flash (2x)                          |   \$4.56 |   11% |
| Key sensing                         |   \$3.76 |    9% |
| RGB                                 |   \$2.79 |    7% |
| MCU                                 |   \$2.72 |    7% |
| Submodule power                     |  ~\$1.52 |    4% |
| USB data                            |   \$1.40 |    3% |
| 102x 100nF (60 of them are per-key) |   \$0.95 |    2% |
| Edge PD gates                       |  ~\$0.61 |  1.5% |
| Everything else                     |  ~\$1.70 |    4% |


i actually spent \$439.27 on 5 tiles, which is ~\$88 a tile. the extra on top of the ~\$47 is shipping and tax (plus the stencil), the magnets, filament and screws, and buying more parts than i used

#### Edge pogo connectors

rev 1 has 8 of the 6 pin ones per tile (4 male, 4 female) at \$1.54 each.

the BS rail is getting cut (see power below), so the edges only need GND, PD+, Tx and Rx. the prices are for 50 male + 50 female.

| option     | pinout                                     |       100 bodies | per tile | PD+ pins a side |
| ---------- | ------------------------------------------ | ---------------: | -------: | -------------: |
| 6P (rev 1) | GND PD PD BS Tx GND \| GND Rx BS PD PD GND | (\$61.69 for 40) |  \$12.34 |         4 (2A) |
| 6P bulk    | same                                       |          \$84.59 |  ~\$6.77 |         4 (2A) |
| 5P         | GND PD PD Tx GND \| GND Rx PD PD GND       |          \$57.12 |  ~\$4.57 |              4 |
| 4P         | GND Tx GND PD \| PD GND Rx GND             |          \$49.14 |  ~\$3.93 |              2 |
| 3P         | GND Tx PD \| PD Rx GND                     |          \$42.79 |  ~\$3.42 |              2 |


- the 6P is 2A a pin, the 3P/4P/5P are 1A
- a tile is way lower power than predicted (TODO: actually mesure)
- fewer pins also means less pogo force for the magnets to fight

i looked for pogo pins for *hours* for rev 1, and the answer was just "buy more of them at once" lol

**probably going with 5P.** its the same 4 GND and 4 PD as rev 1, so still 4A a side, just without BS. that saves ~\$7.77 a tile.

#### Power/PD path

the PD chips, the backfeed diodes, both bucks, the LDO, the comparator stuff and the power caps

**decided: BS+ and PD+ become one rail** that goes across the whole keyboard. that gets rid of the comparator, the bootstrap switch and the ideal diode, and the 5.95V on a 6V part problem goes with them. each port still needs a soft-start, usb only allows 10µF on the port when you plug in.

every rev 1 bug like this came from moving rails around, so i need to go through the power-on order step by step before ordering. cold-start latches: the sequal: the sequal: the sequal

the plan is one buck per tile. the PD rail goes into the buck and everything else on the tile runs off the 5V that comes out.

![one buck power layout](media/rev-2-power.svg)

if the rail is only at 5V the buck just passes it through, so a normal 5V charger still works, rgb and all. Q2 doesnt need the comparator anymore, it can just turn on slowly by itself. the LDO has to move to the 5V side tho, it can only take 16V.

worst case is ~1.5A with the rgb and submodules maxed out, and the buck can do 3A, so one is plenty.

the LEDs get their own switch that starts off. that way a shorted LED cant take the MCU down with it, and they dont flash random colours at power up.

one buck sits at low load a lot more, which is when it whines. the TPS54308 is the same footprint and doesnt do that.

tiles without a cable dont know what voltage the rail is at, so 2 resistors from the PD rail to a spare ADC pin.

hotplug is the annoying one. a tile plugged onto a live edge charges its buck's caps through the pogo pins, so either a small soft-start before the buck or keep those caps small.

the LDO is the only thing between the LEDs and the sensors now, so i need to test that the keys still read clean with the LEDs going crazy.

all that saves a whole buck, its inductor and a few caps.

the backfeed diodes (LM74700) are \$3.43 a tile and only do anything with 2 cables plugged in. the cheap fallback is a normal diode and capping the current in firmware ([power](schematic-design/power.md#single-source-and-the-fallback-is-a-different-topology)), but a normal diode loses ~0.4V, which hurts on a 5V charger.

both PD chips stay. PD on any port is the whole point.

#### Flash (2x)

2 16MB chips, \$2.28 each. U3 runs the firmware, U4 has the settings

U4 was totally unnecessary, i only populated it cuz i could (,,¬⤙¬,,) it stays in the design but actually gets DNP'd this time, with its resistors and cap, and GPIO19 stays saved for it. if anyone does fit it, R13 (the pull-up on its chip select) has to go on too, or a warm reset selects it while booting.

so the settings move to U3. writing to U3 freezes core 0 for ~45ms, but settings save once a minute at most, so just save them when nobody is typing (like when the lights dim after 30s).

U3 is way bigger than it needs to be too. the firmware is ~173KB and the settings use 1MB. 16MB was for steno, so if im not doing steno a smaller chip fits the same footprint. need to check prices.

#### Key sensing

30 hall sensors and 2 muxes

not much to cut here, the GH39F is already the cheap sensor.

#### RGB

30 SK9822-EC20s and the level shifter

the level shifter has to stay, the LEDs need a higher signal than 3.3V can give.

the rgb is pretty much all the power (a tile without it is 0.04A@5V), so bigger, brighter LEDs that can run dimmer for the same light would use less. if i go looking:

- light per mA matters, not max brightness
- so does how much they draw when off. the EC20 is ~1mA each, ~30mA a tile
- one that runs on less than 5V would waste less as heat, the EC20 cant
- it has to fit under the key (3535 maybe, 5050 no)
- SPI like the EC20 so it doesnt use up a PIO state machine, and on LCSC

or i could just get more light out of the ones i have, with a diffuser, something shiny under the switch, or a different keycap shape. thats just printing.

#### MCU

the RP2350B, the crystal and its inductor

nothing to cut.

#### Submodule power

the 2 power switches, the ideal diode and 2 caps

submodules stay, theyre the whole point. with one rail its down to one switch (U16).

rev 2 has to actually unblock them tho, so the magnets and the corner sockets get planned together this time (see mechanical design first). the 5P connectors are shorter than the 6P so theres more edge room for magnets, and the sockets dont have to be right in the corners, the 5 pin contract only cares about rotation.

i should build 1 or 2 real submodules on rev 2 to test the whole thing, like one with just an ID resistor and an encoder, and one with an MCU.

#### USB data

the usb data switch, the ESD protection and the 2 ports

keeping it, people touch the ports.

#### 100nF caps

102 of them, 60 are one per sensor and one per LED

theyre basically free, but its 60 parts to place and JLC charges per part. sharing one cap between 2 keys would halve that, if the datasheets are ok with it.

#### Edge PD gates

4 FETs, 4 transistors and their resistors and caps

**decided: the gates are getting removed.** that frees GPIO0-3 too

the PD gates are only ~\$0.61 a tile, but they take up a lot of space on the board and a lot of parts to place. they can literally just be removed, and the problem they were preventing can be solved mechanically instead of electrically

basicly, on the chassis just make a sort of 'wall' around the male pogo pins that gets inserted into the female side that has a recess. the wall would protect the male pins from getting shorted out by, for example (totally not experience), a metal spoon that snaps to the edge of a tile. this also protects the previously exposed BS+ rail (that totally didn't get shorted out by a spoon once)

TODO: draw diagram

they also took forever to design. i picked the FET twice, fixed gate values that were backwards, worked out the body diode thing, routed 4 extra power pours and wrote firmware rules for them.

the wall doesnt stop a tile plugged onto a live edge from pulling a big spike of current, or too much current going through one joint. with one rail those are the soft-start per tile and the firmware capping the rgb.

#### Everything else

resistors, the other caps, the buttons, the debug connector and the rest of the small stuff

all five 10µF caps are the same 50V part (\$0.39), but only one of them needs 50V. a cheaper one for the other 4 saves ~\$1.50 a tile, but JLC charges a fee for every different part unless its a basic one, so it might not be worth it.

most of the 22 0Ω jumpers can go now that the board works, thats less parts to place.

the reset and boot buttons stay.

### Labor

decided: rev 2 gets assembled by JLC. placing ~400 parts by hand took ~3 hours a board, and i cant afford that time anymore.

that means every part i cut now saves money instead of time. JLC charges per part placed, plus a fee for every different extended part. if everything is on the top side it might even fit their cheaper assembly option.

the pogo connectors still get hand soldered (8 a tile, theyre not on LCSC), unless JLC will take them as consigned parts.

and the mechanical side is still ~3 hours a tile, mostly the switches and magnets (aka the fingernail obliterater 9000™, my fingers hurt...). a few ideas:

- dial in settings more so i don't have to manually sand each switch and keycap
- that would genuinely save like 2.5h per board... so yeah

### Max of 9V input

i was very surprised there was literally only 1 thing wrong with the design\*, and it was a footprint. >~<
C26 and C131 (the buck's input caps) were 0402 footprints but the 50V part is 1206, so a 10V cap went on and the firmware never asks for more than 9V ([build log](build-log.md#2026-12-05-the-one-footprint-mismatch)).

every cap on the PD rail gets a 1206 footprint this time, and i need to check every part's footprint against the size in the BOM before ordering.

### Power and data in different ports

the usb data switch picks port 1 whenever port 1 has power, cuz it cant tell a charger from a pc. so a charger in port 1 and the pc in port 2 just doesnt work.

the fix is letting the MCU pick. a spare GPIO goes on the switch's select line through ~1k so it can override the port 1 default. the default has to stay, the bootloader doesnt drive any pins.

then the firmware picks the port with the pc on it. PD chargers and PCs both say if they do data (the "usb communications capable" bit in what they offer), so pick the one that does. for non-PD stuff, if no usb frames show up in ~0.5s and the other port has power, switch.

a tile with no working firmware still cant get to BOOTSEL on port 2 with a charger in port 1, same as rev 1. unplugging the charger fixes it.

### Debug

rev 1 has the JST SH 3-pin debug connector, but i never had the cable for it.

so rev 2 gets both: 3 pads at 2.54mm (jumper wires or a pogo clip work) and the JST SH footprint, but the JST doesnt get populated. its the standard Raspberry Pi one, so a debug probe with its cable plugs right in if i ever fit it.
