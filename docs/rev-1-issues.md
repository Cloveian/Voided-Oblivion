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
- the buck coils are really tall
- switches not the most consistent (in feel)
- missing silkscreen labels

## Ideas on how to fix those problems

### Mechanical design before the order

rev 1's board got ordered in september, and i only started on the chassis and switches in november. so by the time i found out what the board needed, it was already made. honestly i was just procrastinating on it cuz i didnt want to do it. welp. lesson learned (╥﹏╥)

that one thing caused most of this list. the magnets ended up where the submodule sockets go. some switches hit parts and needed cuts. the magnets had to be 3mm, the 4mm ones hit the pogo housings. and the height just came out however it came out.

so this time the mechanical design happens before the order. export the board from KiCad and check it in the chassis generator. then print a fake board with the outline and the tall parts, and test fit the chassis, switches and magnets on it before ordering anything.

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
- a tile is way lower power than predicted (TODO: actually measure)
- fewer pins also means less pogo force for the magnets to fight

i looked for pogo pins for *hours* for rev 1, and looking again, the answer was just "buy more of them at once" lol

**decided: 5P.** the 6P doesnt really gain anything, one rail shouldnt need more than 4A through an edge. its the same 4 GND and 4 PD as rev 1, so still 4A a side, just without BS. that saves ~\$7.77 a tile.

the pins are only rated 12V tho, probably cuz of arcing when they connect or disconnect. so firmware asks for 9V by default (or 12V if the charger has it, a lot dont). 4A at 9V is still ~36W an edge, way more than it needs.

15V and 20V are an opt-in setting with a warning, the "advanced feature" for people who arent going to yank tiles off mid-use. its less scary than it sounds, more volts means less current. pulling a tile off at 20V is ~0.25A, hopefully only a small spark. plugging one onto a live 20V edge is the worse one, thats what the hotplug soft-start is for.

if this becomes a product i need to ask the pogo vendor what the 12V is actually based on.

#### Power/PD path

the PD chips, the backfeed diodes, both bucks, the LDO, the comparator stuff and the power caps

**decided:** BS+ and PD+ become one rail that goes across the whole keyboard. that gets rid of the comparator, the bootstrap switch and the ideal diode, and the 5.95V on a 6V part problem goes with them. each port still needs a soft-start, usb only allows 10µF on the port when you plug in.

every rev 1 bug like this came from moving rails around, so i need to go through the power-on order step by step before ordering. (more 'cold-start latches: the sequal: the sequal: the sequal' sequals.)

the plan is one buck per tile. the PD rail goes into the buck and everything else on the tile runs off the 5V that comes out.

![one buck power layout](media/rev-2-power.svg)

if the rail is only at 5V the buck just passes it through, so a normal 5V charger still works, rgb and all. the soft-start FET doesnt need the comparator anymore, it can just turn on slowly by itself. the LDO has to move to the 5V side tho, it can only take 16V.

worst case is ~~\~1.5A~~ ~2A with the rgb and submodules maxed out (the LEDs can pull ~1A, see [RGB](#rgb)), and the buck can do 3A, so one is plenty.

the LEDs get their own switch that starts off, that way a shorted LED cant take the MCU down with it, and they dont flash random colours at power up.

one buck sits at low load a lot more, which is when it whines. the TPS54308 is the same footprint and doesnt do that.

i want one that *cant* whine, not just one that usually doesnt (i have pretty sensitive hearing) the TPS54308 only does forced PWM, theres no light load mode at all, so it doesn't skips pulses into the audio range. it switches at a fixed 350kHz, way above hearing. stock isnt great tho, only ~4k at JLC.

the buck can still scream if the load does. the LEDs PWM at 1.5-4.7kHz is probably audible, and the buck would match it. a molded coil (ex. FXL0518) barely makes noise, the big ceramic caps are the ones that summon headaches. so smaller caps on the 5V side, or a polymer one for the bulk.

still need to test it near 5V in, where its going in and out of dropout. thats the one spot i cant check on paper :/

the coils were way too tall too. rev 1 has the APH0630, 2.8mm. with one buck and the real numbers its way less current than the big buck was picked for, so a flat one works. the FXL0518 (C475910) is 1.8mm, 10µH, 3A saturation and 2.5A rms, and theres ~8.8k in stock. a whole mm lower (a mm is a lot :P), and a smaller footprint (5.4x5.2 instead of 7x6.6).

that only holds if the LEDs cant pull more than ~1A in hardware. the firmware cap isnt ideal, so the LED switch should be the same 1A limited switch as the submodules (AP2171), so no new part. then the worst case is 1A LEDs + 1A submodules + the tile, and the coil still has margin.

its 155mΩ instead of 68mΩ, so it runs a bit warmer and on a 5V charger the local 5V sags a bit more (~0.12V at 0.5A instead of ~0.08V).

tiles without a cable dont know what voltage the rail is at, so 2 resistors from the PD rail to a spare ADC pin.

hotplug is the annoying one. a tile plugged onto a live edge charges its buck's caps through the pogo pins. the gates used to ramp the edges over ~1ms, so removing them removed that too.

**decided:** a soft-start in front of the buck. keeping the caps small doesnt work on its own, the buck needs ~10µF at its input anyway. so a P-FET with an RC on the gate between the rail and the buck's caps fixes that. the rail itself barely has any capacitance then, and the caps charge over ~1ms. that also covers the pogo pins not all touching at once, by the time the buck draws anything substantial the whole edge has seated.

its an AO3401A (C15127, basic, \$0.055) with a 10V zener on the gate (FET is only ±12V). at 2A on a 5V charger its ~0.24W and drops ~0.12V, which should be ok.

the port soft-start becomes 2 AO3401As in parallel instead of the AO4407A. one alone cant take 5A, but 2 split it to ~2.5A and ~0.3W each. during the ramp one of them takes most of it, but thats just charging ~10µF so it probably wont matter. that gets rid of the last extended FET (\$3 an order), and every soft-start on the board is the same basic part. at volume its ~2-3¢ a tile more than the AO4407A, break even is ~100 tiles an order.

the LDO is the only thing between the LEDs and the sensors now, so i need to test that the keys still read clean with the LEDs going crazy.

all that saves a whole buck, its inductor and a few caps.

the backfeed diodes (LM74700) are \$3.43 a tile and only do anything with 2 cables plugged in. a normal diode is out, at 5A it would burn ~2.5W. but the same chip comes in SOT-23-6 (LM74700QDBVRQ1, C2941042) for \$0.59 instead of \$1.55, so ~\$1.55 a tile for the whole thing. the 2 pins it drops were NC anyway, need to check the pinout still has EN. the FET (NCE4009S) burns ~0.3W at 5A.

both PD chips stay. PD on any port is the whole point.

they might become CH224Qs tho. \$0.41 vs \$0.81 for the FUSB302, so ~\$0.80 a tile. with no gates every charger feeds the same rail, so firmware has to see what all of them offer and pick one voltage for everything. the CH224Q does that over I2C: it reads the chargers full offer (the "usb communications capable" bit too), the max current, and sets the voltage. it does the PD part itself, so firmware just reads and writes registers.

a few problems with it:

- I2C only works with a resistor on CFG1, and the lowest one is 9V. so every PD charger goes to 9V as soon as its plugged in. probably ok, 9V is the safe one anyway
- the address is fixed, so 2 chips a tile still need 2 I2C buses, same as rev 1
- its DP/DM cant go on the usb data lines, it does QC handshakes on them. leave them off the port and short DP to DM
- the datasheet only says the full offer is readable under 100W

need to test a 100W charger and a 5V only PD charger (does it fall back to 5V?) before switching. a breakout wired to a rev 1 tile should be enough for that.

#### Flash (2x)

2 16MB chips, \$2.28 each. the main one runs the firmware, the second one has the settings

the second one was totally unnecessary, i only populated it cuz i could (,,¬⤙¬,,) it stays in the design but actually gets DNP'd this time, with its resistors and cap, and GPIO19 stays saved for it. if anyone does fit it, the pull-up on its chip select has to go on too, or a warm reset selects it while booting.

so the settings move to the main flash. writing to it freezes core 0 for ~45ms, but settings save once a minute at most, so just save them when nobody is typing (like when the lights dim after 30s).

the main flash is way bigger than it needs to be too. the firmware is ~173KB and the settings use 1MB. 16MB was for steno, so if im not doing steno a smaller chip fits the same footprint. the 4MB W25Q32 is \$1.26 and the 2MB GD25Q16 is \$0.57, vs \$1.97 for the 16MB.

but the 16MB is a basic part at JLC and all the smaller ones are extended, so on a small order the \$3 fee eats the saving. rev 2 keeps the 16MB, switch at volume. a steno submodule could hold the dictionary instead.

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

**decided: XL-5050RGBC-2812B** (C22461793, riskable suggested it). turns out 5050 does fit, next to the sensor at 45°.

how it does on the list:

- ~2-3x the light per mA, so the same look should be ~0.15-0.25A a tile instead of ~0.5A
- 0.3mA each when off instead of ~1mA
- runs down to 3.5V, so a 5V charger sagging at the far tile matters a lot less (the EC20 wants 4.5V)
- \$0.03 instead of \$0.09, ~\$1.80 a tile, and theres ~670k in stock
- not SPI, its WS2812 style. but it doesnt need PIO either, the SPI can send each bit as 3 bits at ~2.4MHz with DMA. it just cant have gaps over 35µs in a frame

what changes:

- the clock pin is free, and the level shifter only needs 1 channel now. it still has to be there, it wants 0.7xVDD
- full white is ~1.08A for 30, so the 1A LED switch is the real limit, the coil math still holds
- its 1.6mm tall instead of 0.65mm, and it sits right under the stem (the clear PETG stem is the light pipe), so it adds ~0.5mm to the total tile height
- the LED driver gets rewritten, and the rgb cap is just PWM values now (no more global brightness)

dim colours might look worse tho. the SK9822 dims by turning the current down and keeps all 255 steps, these only do PWM. at my brightness thats ~11%, so ~28 steps a colour. solid colours are fine, slow fades might step.

if the height doesnt work out, the backup is the SK6812MINI-C (C7423117). its 3.7x3.5 and 1.1mm, the same height as the sensor so it adds nothing, with ~60-70% of the XL's light (still way more than the EC20). its the same WS2812 style, so nothing else changes. \$0.056, so ~\$0.80 a tile more than the XL. only ~8.8k in stock tho. thats ~290 tiles, probably enough for rev 2 but not a kickstarter.

the datasheet i have says XL-5050RGBC-WS2812B, the part is XL-5050RGBC-2812B-S. make sure theyre the same before ordering. and get all of them from one batch, cheap ones vary in colour.

#### MCU

the RP2350B, the crystal and its inductor

the chip stays, but the crystal can be way cheaper. the ABM8 is \$0.60, the Yangxing X322512MSB4SI (C9002) is \$0.07, a basic part, and the same 3225 size. thats ~\$0.53 a tile.

it wants 20pF of load instead of 10pF, so the crystal's load caps go from 15pF to ~33pF. the Pico 2 guide specifically picks the ABM8 tho, so i need to check the Yangxing's ESR against the RP2350 before switching. if its wrong the tile might not boot.

#### Submodule power

the 2 power switches, the ideal diode and 2 caps

submodules stay, theyre the whole point. with one rail its down to one switch (the 1A submodule one).

rev 2 has to actually unblock them tho, so the magnets and the corner sockets get planned together this time (see mechanical design first). the 5P connectors are shorter than the 6P so theres more edge room for magnets, and the sockets dont have to be right in the corners, the contract only cares about rotation.

the connector itself is changing too, see [submodules](#submodules) below.

#### USB data

the usb data switch, the ESD protection and the 2 ports

keeping it, people touch the ports.

the ESD chips can be cheaper tho. the TPD2E2U06s are \$0.33 each, an SRV05-4A (C20615829) is \$0.03, so ~\$0.60 a tile. its a JLC preferred part, so no extended fee either. its a SOT-23-6 so they need a new footprint, and its 4 channels, so each one can cover CC1/CC2 as well as D+/D-.

#### 100nF caps

102 of them, 60 are one per sensor and one per LED

theyre basically free, but its 60 parts to place and JLC charges per part. sharing one cap between 2 keys would halve that, if the datasheets are ok with it.

the ones on 3V3 and 5V can be the 16V basic part (C1525, \$0.001) instead of 50V. only like \$0.10-0.25 a tile, but its free.

#### Edge PD gates

4 FETs, 4 transistors and their resistors and caps

**decided:** the gates are getting removed. that frees GPIO0-3 too

the PD gates are only ~\$0.61 a tile, but they take up a lot of space on the board and a lot of parts to place. they can literally just be removed, and the problem they were preventing can be solved mechanically instead of electrically

basicly, on the chassis just make a sort of 'wall' around the male pogo pins that gets inserted into the female side that has a recess. the wall would protect the male pins from getting shorted out by, for example (totally not experience), a metal spoon that snaps to the edge of a tile. this also protects the previously exposed BS+ rail (that totally didn't get shorted out by a spoon once)

TODO: draw diagram

they also took forever to design. i picked the FET twice, fixed gate values that were backwards, worked out the body diode thing, routed 4 extra power pours and wrote firmware rules for them.

the wall doesnt stop a tile plugged onto a live edge from pulling a big spike of current, or too much current going through one joint. with one rail those are the soft-start per tile and the firmware capping the rgb.

#### Everything else

resistors, the other caps, the buttons, the debug connector and the rest of the small stuff

all five 10µF caps are a 50V X7R part at \$0.39 each. the X5R version (CL31A106KBHNNNE, C13585) is still 50V and 1206, and its a basic part at \$0.06. X5R is only rated to 85°C, should be ok in a keyboard. thats ~\$1.64 a tile, and no extended part fee.

the 22µF caps cost me \$0.17 each, but the same part is a basic part at JLC for \$0.05. thats another ~\$0.49 a tile just from JLC buying them.

the boot button stays, but reset can go (~\$0.19 and a part to place). unplugging and plugging back in while holding boot does the same thing.

except with one rail, a tile in the middle of the keyboard is still powered by its neighbors when its unplugged, so it has to come off the keyboard too. should be ok, its only for when the firmware is really broken. `update.py` and the 1200 baud trick cover everything else.

a RUN pad next to the debug pads costs nothing, so i can still reset it with tweezers if i need to.

### Labor

decided: rev 2 gets assembled by JLC. placing ~400 parts by hand took ~3 hours a board, and i cant afford that time anymore.

that means every part i cut now saves money instead of time. JLC charges per part placed, plus a fee for every different extended part. if everything is on the top side it might even fit their cheaper assembly option.

that extended fee is \$3 per different part per order, and rev 1 has 35 of them, so ~\$105 an order. on 5 tiles thats ~\$21 a tile. after everything on this page its ~20, so ~\$60. the easy ones are resistors and caps with a basic version: 33Ω (C25105), 100Ω (C25076), 49.9Ω (C25120), 22Ω instead of 27Ω for USB (C25092), and a basic 1206 4.7µF 50V (C29823). the buck feedback could go basic too (75k/10k + 100pF) but that needs checking against TI's numbers. at volume it mostly goes away.

the pogo connectors still get hand soldered (8 a tile, theyre not on LCSC), unless JLC will take them as consigned parts.

if i switch to mid-mount usb-c ports (sunk into a notch in the board edge, so theyre way lower), those get hand soldered too. theyre standard PCBA only, and one part like that would push the whole board off the cheap option.

the one id use is the HRO TYPE-C-31-M-13, the mid-mount version of the M-12 everyone uses. 16 pin, 20V 5A, on LCSC. theres an A to E, the M-13C (C2848620) is the cheapest (\$0.17) with the most stock (~6k). need to check which letter is for a 1.6mm board. KiCad doesnt have a footprint for it, so i draw it from HRO's drawing.

and the mechanical side is still ~3 hours a tile, mostly the switches and magnets (aka the fingernail obliterater 9000™, my fingers hurt...). a few ideas:

- dial in settings more so i don't have to manually sand each switch and keycap
- that would genuinely save like 2.5h per board... so yeah

### Max of 9V input

i was very surprised there was literally only 1 thing wrong with the design\*, and it was a footprint. >~<
the buck's input caps were 0402 footprints but the 50V part is 1206, so a 10V cap went on and the firmware never asks for more than 9V ([build log](build-log.md#2026-12-05-the-one-footprint-mismatch)).

every cap on the PD rail gets a 1206 footprint this time, and i need to check every part's footprint against the size in the BOM before ordering.

### Power and data in different ports

the usb data switch picks port 1 whenever port 1 has power, cuz it cant tell a charger from a pc. so a charger in port 1 and the pc in port 2 just doesnt work.

the fix is letting the MCU pick. a spare GPIO goes on the switch's select line through ~1k so it can override the port 1 default. the default has to stay, the bootloader doesnt drive any pins.

then the firmware picks the port with the pc on it. PD chargers and PCs both say if they do data (the "usb communications capable" bit in what they offer), so pick the one that does. for non-PD stuff, if no usb frames show up in ~0.5s and the other port has power, switch.

a tile with no working firmware still cant get to BOOTSEL on port 2 with a charger in port 1, same as rev 1. unplugging the charger fixes it.

### Debug

rev 1 has the JST SH 3-pin debug connector, but i never had the cable for it.

so rev 2 gets both: 3 pads at 2.54mm (jumper wires or a pogo clip work) and the JST SH footprint, but the JST doesnt get populated. its the standard Raspberry Pi one, so a debug probe with its cable plugs right in if i ever fit it.

### Intertile UART

9.375 Mbaud works with 0 bad, but id like headroom for 18.75. the links are long (up to ~290mm for a flipped east neighbour), so at those speeds ringing is probably the problem.

routing priority on rev 2: analog first, the links right after, then everything else. but keep them apart from each other, the links have the fastest edges on the board and the sensor lines are high impedance. not side by side, not stacked on neighbouring layers without GND between, and cross at 90° if they have to. and keep the links over solid GND, away from the corner socket holes.

the 0Ω on each Tx are the series termination spots. try 22Ω and 33Ω on rev 1 at 18.75 to pick the value.

### Submodules

**decided:** the corners go I2C, and ID goes away.

the old dumb module was an ID resistor and 2 GPIO. thats an encoder and not much else.

Rx and Tx already land on I2C pins on every corner, Tx on SDA and Rx on SCL. so a module with no MCU can have an OLED, an IO expander with 16 buttons, a magnetic knob (AS5600), haptics, an IMU, whatever.

both hardware I2C blocks are already used by the 2 PD chips (same address, so they need separate buses), but they can be shared. I2C0 reaches PD1, TR and BL, I2C1 reaches PD2, TL and BR, so firmware just switches which pins the block is on between transactions. with the CH224Q the PD side barely talks anyway.

the new connector is 4 pins, `SDA GND 5V SCL`. 5V stays off the ends and next to GND, same rules as before.

the "5V" is really ~4.3-5.25V. on a 5V charger the buck just passes it through, so the far tile can sag that low. modules have to be fine with that.

what changes on the tile:

- 4.7k pull-ups to 3V3 on SDA/SCL at every corner. also gives empty corners a real level, so the E9 thing goes away
- ~100-220Ω in series on SDA/SCL. rev 1 has them going straight into the MCU, and modules get plugged in live
- the ID divider, its series resistor and its cap come off (12 parts a tile), and GPIO42-45 are free again

every module carries a 24C02 EEPROM at 0x50 (~\$0.05) that says what it is. an address alone only says what chip is there, not what the module does. its the Raspberry Pi HAT idea. presence is just scanning the bus every ~100ms.

the corner rail stays on. a module has to be powered to answer, and with the pull-ups on the tile an unpowered module gets back-powered through SDA/SCL anyway. the submodule switch's 1A limit is still there for shorts.

smart modules speak I2C too, they just answer at 0x50 like everything else. 1MHz should be plenty for knobs, screens and steno lookups. if something ever needs more speed, the descriptor can say "switch to UART" and both sides swap the pin function, but not until something needs it.

not exactly sure on this one, but it is an *idea* (even if not that practical). the state machines dont have to be stuck to edges. 90% of the time a tile only uses 2 edges, so they could be a pool that gets handed out when discovery runs:

| layout | edges used | SMs used (edges + relay) | free |
| --- | --- | --- | --- |
| end of a row | 1 | 2 + 2 | 8 |
| middle of a row | 2 | 4 + 2 | 6 |
| middle of a 2D grid | 4 | 8 + 2 | 2 |

edges would always win, corners get whatever is left. discovery already knows which edges have a neighbor from the Rx pull-down, and an empty edge doesnt need an SM to notice one showing up later.

corners work on plain I2C without any, so the free ones would be extras a module can ask for in its descriptor: the fast UART mode, driving WS2812s, a PIO quadrature decoder. on a 2D grid it might not get one, but it still works.

each PIO block only has 32 instructions for all 4 of its SMs tho, so every program a block might run has to fit or get reloaded. the link UART programs are already in PIO0/PIO1, so a corner borrowing an idle edge SM for the fast UART mode costs nothing. anything else (WS2812, quadrature) has to fit next to them, or go on PIO2 with the relays.

what i lose:

- reading a module with the rail off
- a pot wired straight to the ADC. that needs an I2C ADC or an AS5600 now

the cheapest "dumb" module is probably a CH32V003 now (~\$0.10-0.15). its cheaper than most I2C chips, and it can be the descriptor, read an encoder and its button, and answer on the bus.

this can get tested on rev 1 before anything is ordered. put the pull-ups on the module, open up one corner of the chassis and plug something in.
