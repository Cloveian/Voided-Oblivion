# Intertile Communication

## Identify
The modules need to communicate with each other, but how?

### Main (99% of the time) setup
Most of the time, for people that would actually use this, it would probably be in these layouts:

80% 3 tiles (portrait)
![](../media/layouts/80-percent.png)

100% 4 tiles (portrait)
![](../media/layouts/100-percent.png)

less common but still pretty common (in my estimate)
60% 2 tiles (landscape)
![](../media/layouts/60-percent.png)

So i would like to keep 1000Hz polling+good latency for setups with less than 5 tiles.


### Info That Needs to Be Sent out from Central
- Keypress actuation point
- RGB instructions
- Firmware updates
- PD gates
- Tile coordinate/slot assignment
- Frame sync
- "release your keys" / reset

### Data That Needs to Be Sent to Central
- Key presses
- Where/how many tiles there are
- PD negotiation from peripherals
- Submodules what and where
- Errors/Faults
- PD Edge switch states
- 'I'm alive ദ്ദി(˵ •̀ ᴗ - ˵ ) ✧'

### Bidirectional Data
- Submodule data
- Power Delivery partitioning

### Relevant constraints
- Sub-1 ms latency
- 1000Hz polling rate (can have others, but must support 1000Hz)
- N-key rollover
- Per-key RGB

### What has to be managed/controlled
- USB-HID stack
- Inter-tile UART (PIO)
- Submodule UART (hardware+PIO)
- Power delivery PHY I2C
- Mux select+ ADC input

### Hardware locked stuff
- 4 full-duplex links per tile
- garbage frames on hot unplug
- 1000 Hz is max rp2350 usb speed



## Brainstorm

### latency

Originally (in [comms](../design-choices/comms.md#the-latency-problem)) i estimated latency with per-hop wire time times number of hops: *"0.12ms/hop x 4 hops = 0.48ms"* now that the hardware is finalized it is no longer accurate.

The thing is that it all depends on the tile layout. by design, a tile (specifically central) can receive data from all 4 (only 3 if central because of the usb) at the same time, so for larger arrays this can be taken advantage of via the central creating a 'data-flow map' on discovery. it should avoid merges unless absolutely necessary as that has costs. 

But, most of that doesn't matter because like 99% of the time, layouts will be 1 row so there is no fancy path to make, and no merges

### data flow path thingy

so like idk im just a girll™

i can think harder about that later

### how should communication happen (╭ರ_•́) (scheduling)

|                | how it works                                                      | why not                                   |
| -------------- | ----------------------------------------------------------------- | ----------------------------------------- |
| **Polled**     | central asks, peripheral answers                                  | simple, but slow and ineffesent           |
| **Autonomous** | just say stuff whenever                                           | not consistant, needs 'store and forward' |
| **Scheduled**  | central assigns each peripheral a window where it gets a 'talking stick' | needs 'global' clock of some sort         |


### how is data sent to central? (upstream)

Ive been thinking in the back of my head from the start that if we do some sort of 'frame' or 'window' type thing then that would avoid the problem of colliding data and that makes stuff a lot faster if we don't need to worry about it.

options: 
- relay each received bit from down stream as it arrives (when not in its own 'window')
- relay each byte as it is received (can count bytes for timer)
- 'store and forward' aka relay a 'frame' at a time


### how is data sent to peripherals (down stream)
This data is probably not very time sensitive, it can afford 'store and forward', i see a few ways of doing it:
- Central puts address at front, and any data received from central is read by each tile on the way and if 'this message isn't for me' then it will continue down the path, if 'this message is for me' then it doesn't continue.
- Same as above but sent to every tile every time
- Same frame/window method as 'send to central' data, but this time it's the other way and would have to be sent to every tile
- Frame method, but only relay frames that need to be relayed further

### What data is sent upstream every frame?

| Data                 | priority | notes                                                                                             |
| -------------------- | -------- | ------------------------------------------------------------------------------------------------- |
| Key presses          | 10       | normalized, digital                                                                               |
| per key analog value | 7        | normalized                                                                                        |
| slot                 | 6        | assigned during discovery then infured via timing                                                 |
| general status       | 8        | 'I'm alive ദ്ദി(˵ •̀ ᴗ - ˵ ) ✧' any (power) sense info, firmware version, pd gate(s) status, etc. |
| submodule info       | 9        | like input devices and stuff (ex. rotery encoder)                                                 |
| envelope             |          | sync, flags, etc.                                                                                 |


### What baud speed?
depends on what data needs to be sent:
the raw size of data being sent upstream

| data                                             |  bytes |                                                        |
| ------------------------------------------------ | -----: | ------------------------------------------------------ |
| key presses                                      |      4 | 30 bits                                                |
| per key analog                                   |     30 | 30 x ~~12-bit~~ 8 bit is standard for analog keyboards |
| slot                                             |      0 | position in the frame is the slot                      |
| general status                                   |      3 | one rotating register per frame                        |
| submodule info                                   |     13 | length byte + payload (probably for all 4)             |
| envelope                                         |      5 | sync, flags, counter, CRC16                            |
| something else i will <br>realize i forgot later |      9 | mainly buffer and 64 total is nice number              |
| **total**                                        | **64** | plus whatever there is room for                        |


rapid trigger is run locally per tile so it can scan way faster than 1kHz and run debounce stuff or whatever.

**5(-1 (Central)) x 64 = 256 B per period**

PIO divides the 150MHz system clock by whole cycles per bit, and it has to be whole
options:

| cycles/bit |    baud | 256 B takes |
| ---------: | ------: | ----------: |
|          8 | 18.75 M |      137 $\mu$s |
|         16 | 9.375 M |      273 $\mu$s |
|         32 | 4.688 M |      546 $\mu$s |
I want to pick the fastest stable option (for scalability)


#### Ringing and series termination
uart trace lengths(2D mm):

| Connection |     Tx |     Rx |
| ---------- | -----: | -----: |
| N          |  38.48 |  40.93 |
| E          | 129.43 | 158.73 |
| S          |  92.92 | 107.27 |
| W          |  52.13 |  60.13 |


Longest link is a flipped neighbour on E: 129.43 Tx + 158.73 Rx = ~288 mm.
Main use cases:
E: 129.43 Tx + W: 60.13 Rx = ~190 mm
W: 52.13 Tx + E: 158.73 Rx = ~211 mm
The longer paths are also the main use case paths. *Yippee.* ✺◟(¬_¬)◞✺

ngl a lot of this is just 'does it work in practice' so ill just have to test it


## Select

### upstream data

i do some ~~meth~~ maths for these:

|          |     per hop | window, 5 tiles |
| -------- | ----------: | --------------: |
| **bit**  | **~~\~7 ns~~ ~~\~55 ns~~ ~80 ns measured** |      **273 $\mu$s** |
| byte     | 1.07 $\mu$s |          277 $\mu$s |
| frame    |       68 $\mu$s |          546 $\mu$s |
~~byte gains clean regenerated data every hop, byte counting (free clock/sync) and only loses ~4$\mu$s vs bit relaying and gains that back with (probably) more reliable data stream.~~
bit it is. the relay SM in [relaying](#relaying) samples mid bit and puts out a full width bit, so it regenerates every hop anyway (the main thing byte had going for it), at ~half a bit per hop. the sync byte counting gave for free comes off the scheduled windows instead.
frame was never really a option cuz it sucks and is slow and yeah.
### scheduling

- Polled
	round trip per tile, scales horribly
- Autonomous
	better, but would requires storing frames for collisions
- Scheduled
	needs global clock, but best latency and efficient

Autonomous gone cuz it needs storing (already shot down), polled.... just *bleh*. 
The only real option **Scheduled**

### downstream

- address, consume data
	don't send more unnecessary data downstream
- address, relay every time
	one path for every frame, less to get wrong
- window method, reversed
	every tile all the data, specific frames for specific tiles, (probably have a all frame)
- only relay frames that need it
	doent really gain much

unlike what i originally thought relaying further doesn't really cost anything (all pio), so its between address, and frames. since we are already going to have to make a scheduler might as well make both the same.
**Scheduled frames**

### relaying

"all pio" only holds if a SM does the relaying itself. there's no path from one SM's FIFO to another, so with the plain uart rx + tx programs core 1 (or DMA) has to carry every byte, and core 1 only gets ~9.6 $\mu$s before the 9 byte rx buffer runs over (measured in hwtest, a 40 $\mu$s pass drops bytes)

but a SM can read *any* pin, so it can *be* the relay:
- sample the far side's Rx mid bit, put it straight out on the near side's Tx, held a full bit
- ~half a bit per hop (~~\~55 ns~~ ~80 ns measured) vs 1.07 $\mu$s for byte relay, and the bit widths still get regenerated every hop
- it lives in the PIO block that owns the Tx pin, inputs are readable from any block
- the same SM sends the tile's own bytes in its window, so one program per out side, relay or send
- `push noblock` lets the tile see what went past

the path only ever needs 2 sides per tile, one towards central and one away, so 2 relay SMs per tile and no merges. the in/out sides are just data discovery hands out, so 3 sided tiles (T shapes) can come later without changing anything above it

#### relay SM, measured

`hop` in hwtest, on PIO2 cuz PIO0 / PIO1 are full of uarts. it moves an edge's Tx pin over to PIO2 (funcsel 8) while it runs and gives it back after. with only 2 tiles the chain is an echo: tile 4 relays tile 2's W straight back out the same edge, and tile 2 runs a PIO stopwatch (Tx low, count 2 cycle loops till its Rx goes low, 13 ns a count). at full clock a link bit is 16 cycles.

```
    wait 0 pin 0         ; done 2 cycles after the real edge, input sync
    set x, 8 [6]         ; first mov on cycle 10, it reads the pin as it was on 8 (sync again)
bit:
    mov pins, pins [14]  ; start + 8 data
    jmp x-- bit
    mov pins, pins       ; stop, straight back to the wait
```

| | round trip | |
| --- | ---: | --- |
| `thru`, a 1 cycle copy | 8 cycles, 53 ns | both wires, both input syncs, the pads |
| `mid`, the relay | ~~14 cycles, 93 ns~~ 16 cycles, **106 ns** | 64/64 shots, no jitter at all |

so the relay itself is 8 cycles (53 ns) over a wire, and a hop in a chain is about half of `thru` plus that, **~80 ns**. the ~55 ns guess was close enough. stress through it was 3000/3000 frames, 0 bad, 0 lost, and ping RTT through it twice was 57-73 $\mu$s, same as without.

the 93 ns was sampling at 6 of 16, not mid bit. the input sync is on the `mov` too, not just the `wait`, so a `mov` on cycle 8 reads the pin from cycle 6. `[6]` puts it on a real 8 and costs 2 cycles

first try lost every single frame tho. the stop bit `mov` still had the `[14]` on it, so the SM got back to the `wait` 6 cycles after the next start bit had already gone, and back to back bytes slipped 6 more each byte. by the third byte it was sampling the wrong bit. one lone edge (the stopwatch) never shows that, it took real frames

### the 1 ms frame, the details (draft, nothing picked)

Scheduled won, but not *how*, and it's the thing the relay SM is waiting on to be the real tx program. nothing in here is decided, the "lean" lines are just where i'd start.

#### where the 1 ms comes from

| | how | |
| --- | --- | --- |
| **host SOF** | the central starts every frame off the host's start of frame | the frames stay locked to the polls, so the report can be timed to land right before one. embassy-usb doesn't expose SOF, but the RP2350's USB block has `SOF_RD` (frame number) and `SOF_TIMESTAMP_LAST` (48 MHz stamp of the last one) in the PAC, and core 1 could just look every pass (4 $\mu$s) |
| central's own timer | free running 1 ms off the crystal | simple, but it drifts against the host's, so how long a report sits waiting for a poll wanders 0-1 ms |

lean: SOF, and a central with no host (just on a charger) falls back to its own timer.

**Decision:** SOF. consistent latency matters more than lower latency, so the frame gets locked to the host and every tile samples on SYNC, even tho send on change would average about the same (~0.6-0.7 ms) with a wider spread.

#### how the tiles find the frame

| | how | |
| --- | --- | --- |
| **SYNC every frame** | the central sends a short SYNC down at frame start, every tile stamps its start bit | resyncs every 1 ms. crystal drift over 1 ms at ~50 ppm is ~50 ns, way under a bit, so a missed sync is nothing |
| sync once, free run after | | needs a drift story and gains nothing |

lean: every frame. downstream is the other wire (the links are full duplex), so SYNC never fights upstream data. how SYNC travels down (bit relayed ~80 ns a hop, or store and forward, a few $\mu$s + up to a 4 $\mu$s tick a hop) only shifts each tile's clock by its own constant, and the guard time eats that.

#### the upstream windows

64 B a tile at 9.375 M is 68 $\mu$s, plus a guard between windows. with a 4 $\mu$s guard:

| tiles | windows |
| ---: | ---: |
| 2 | ~144 $\mu$s |
| 3 | ~216 $\mu$s |
| 4 | ~288 $\mu$s |
| 12 | ~864 $\mu$s, about the most that fits at 9.375 M. 18.75 M doubles it |

slot = place in the order, handed out off discovery (`HERE` already has every tile's hops). a tile scans (164 $\mu$s now) right before its own window so it sends the freshest data, rapid trigger keeps going locally in between.

#### where the frame sits against the poll

if the windows start right on SOF, everything's in by ~300 $\mu$s with 4 tiles and then the report just sits ~700 $\mu$s waiting on the next poll. starting them at SOF + an offset, so the last window ends just before the next SOF, puts key -> report at ~0.3-0.4 ms. the offset depends on *when* in the 1 ms the host takes the interrupt IN, which is a host thing and needs measuring (`SOF_TIMESTAMP` vs when the IN goes out), and might differ between OSes

#### everything that isn't key data

`HERE`, `ANSWER`, `UPDATE_ACK`, `CHANGED` and the rest go up the same wire.

- the 9 B of 'something else' in each window as a slow side channel
- a free part after the windows, core 1 store and forward like now

lean: the free part. ~700 $\mu$s a frame of it with 4 tiles, and none of that stuff is time critical. downstream has the whole other wire anyway.

#### what the upstream Tx does when

| when | upstream Tx |
| --- | --- |
| someone else's window | relay SM, bit relay from the downstream side |
| my window | send my 64 B |
| free part | uart tx, core 1 store and forward |

one program can do relay or send (the [relaying](#relaying) plan already says that), and the free part is just 'send'. the hard bit is who flips modes at the window edges:

- core 1 off its DWT tick (`exec` a jmp into the SM). the tick is 4 $\mu$s, so the guards can't be shorter than that
- the SM times its own window, counting bytes, or an `irq` from the rx SM when it sees SYNC. tighter guards, more PIO

#### merges

2 rows / T shapes have two downstream branches into one tile. with windows only one branch talks at a time, so the relay SM just needs its in pin switched per window. a single row (99% of layouts) never needs it.

#### open

- SOF -> poll offset on a real host
- ~~slot order, furthest first or nearest first (same total, changes who's freshest)~~ furthest first, the far ones have the most hops to go
- guard size, which comes down to who flips the modes
- whether the free part needs its own scheduling once there's like 16 tiles all wanting to talk
- SYNC down bit relayed or store and forward

### core 1 loop

The hwtest loop just does whatever is waiting. It drains every rx fifo, runs each frame's handler right there, and copies a frame ~10 times on the way (parser -> `pl` -> 3 waiting slots -> back out -> sender), with grid / remote / canvas on the same core too. a flooded 64 B frame came out at 10-20 $\mu$s against the 9.6 $\mu$s rx buffer, and thats the bottom 2 lagging in bad apple.

so the real one is planned down to the cycle:

- rx through DMA rings. one channel per edge (CH1-4, CH0 is the LED SPI), byte reads off the PIO RXF (the rx program leaves the byte in bits 7:0) into a 256 B ring aligned to its size. `TRANS_COUNT` mode `ENDLESS`, so it never stops and never needs chaining. core 1 reads `CH_WRITE_ADDR` for the head. 256 B is ~270 $\mu$s at full rate, so the rx buffer stops being the budget. 1 KB of RAM
- fixed tick off the DWT cycle counter. every pass starts exactly `TICK` cycles after the last, and one that runs over counts as `late` (the plan broke). `TICK` starts at 600 (4 $\mu$s) and gets set from the measured steps
- every pass is the same 3 steps: up to `K_RX` bytes parsed per edge, up to `K_TX` bytes into each tx fifo (joined to 8 deep, ~8.5 $\mu$s of runway), then exactly one job: route a frame, take a send from core 0, or a PONG
- zero copy. rx parses straight into a 64 B slot and after that only the slot index moves. core 1 owns the rx slots, core 0 owns its tx slots, they go across on `heapless::spsc` queues and come back the same way. a slot going to several places keeps a bitmask of who still has it
- forwarded frames go out byte for byte, CRC and all, so core 1 never works out a tx CRC. core 0 does the CRC on the frames it makes. `counter` is the sender's own seq now, not per link, so the per link `lost` count goes away and stress counts off the DATA seq
- core 1 only knows links. bytes, CRC check, routing, PING -> PONG. grid, remote and canvas are plain core 0 code on `send` / `recv`, and most of the atomics between the cores go with it

#### Routing, a tree

- the edge the first `COORD` of an epoch came in on is the parent
- `HERE` only goes up to the parent. core 1 learns `route[id] = edge` off every `HERE` going past, and those edges are the children
- `ASK` / `ANSWER` / `PIXELS` go by the `to id` at payload 0..4: core 0 if its me, `route[id]` if i know it, up to the parent if i dont
- `GATES` / `WALK` (and `t all`) go to core 0 and the whole tree, every child plus the parent minus the edge it came in on, so one sent from a tile that isn't the central still gets everywhere
- `COORD` only goes to core 0, every hop makes its own
- no dupes, so no dedupe table either

Decision: startup on first plug-in (discovery + tree) aims for 1000 ms.

DMA rx rings, a fixed tick, zero copy and tree routing. In the lib as `link_core.rs`.

#### budget

At 150 MHz all 8 streams at full rate is ~7.5 B/$\mu$s against 150 cycles/$\mu$s, so ~20 cycles per byte for *everything*. With `K_RX` 5 and `K_TX` ~~4~~ 5 a tick moves a bit more than the 3.7 B that arrive in 4 $\mu$s, so a burst gets caught up on.

| step | estimate | measured |
| --- | ---: | ---: |
| rx byte (ring read, parse, table crc) | ~12 cycles | ~~45~~ ~10 a payload byte, the rx step tops out ~350 with a frame ending in it |
| tx byte (slot read, fifo write) | ~6 cycles | ~25 |
| one job | ~150 cycles | 120-180 |
| idle pass, nothing coming in | | ~240 |
| worst pass (4 x 5 rx, 4 x 5 tx, a job, loop) | ~540 of 600 | ~~600~~ ~550, 2 way stress on one edge, 0 late in 4 s |

The estimates were *way* off on rx. The first go was ~60 cycles a byte cuz the parser state lived in the `Edge` struct and every write into the slot made the compiler store all of it again, so now it sits in locals for the pass and goes back once at the end. Pulling `rx()` out into its own function to get it more registers made it worse (~+100 an idle pass, a call and a full register save per edge), so it stays inlined. What did it was giving payload bytes their own inner loop, only ring, tail, slot pointer, `n` and `crc` live, and it comes out unrolled 4 at ~8 instructions a byte. sync, kind and the crc bytes still go one at a time through the rest.

So the real numbers say all 8 at full rate is ~~\~4 x 5 x 45 + 4 x 5 x 25 + a job, ~1600 cycles~~ more like 4 x 5 x 10 + 4 x 5 x 25 + per edge overhead + a job, ~1000 cycles, which still doesnt fit in 600. On a tree a tile only ever has 1 or 2 streams busy at once tho, and bad apple on 4 tiles came out 0 bad, 0 dropped, 0 unrouted, with ping at 54-62 $\mu$s (~~30~~, store and forward plus waiting on a tick at each end). Getting the full case in means cycles per byte down or `TICK` up, thats the deal

#### Bad apple, measured

23 s of video at 30 fps, every tile got its ~690 PIXELS with 0 bad. tile 2 (far corner) got 285 through 5 and 407 through 3, cuz every rescan builds a new tree and whichever `COORD` lands first wins, but they add up to the frames so nothing came in twice.

#### what's left

- ~~store and forward vs cut through on core 1~~ store and forward. the latency path is bit relay on the relay SM now, core 1 only carries the rest
- ~~whether core 0's sends pick an edge themselves (HELLO, COORD) or always go through the router~~ both, `Out::Edge` for HELLO / PING / COORD / DATA and `Out::Route` for the rest
- ~~rx at ~45 cycles a byte, 4x the plan~~ ~10 a payload byte now. tx at ~25 is next if the full 8 stream case ever matters
- everyone frames only go along a tree, so `g all` / `t all` run discovery first (~20 ms)

### baud rate

i want the highest one that is consistent/stable, which is a different question.

|             |        bit | sample at |           early margin |
| ----------- | ---------: | --------: | ---------------------: |
| 18.75 M     |      53 ns |     27 ns |     17 ns = 2.5 cycles |
| **9.375 M** | **107 ns** | **53 ns** | **43 ns = 6.5 cycles** |
| 4.688 M     |     213 ns |    107 ns |    97 ns = 14.5 cycles |

18.75 saves 137 $\mu$s out of 1000 vs 9.375. basically irrelevant; USB caps at 1kHz so there's not much to gain. 

I can probably test 18.75 later, 9.375 is enough/safe.

**9.375 Mbaud, 16 cycles/bit**

