# RGB Streaming

## Identify
i need some way to conroll the rgb from a host (linux/windows/mac)

### Relevant constraints
- **Works from linux** (and maybe windows and mac good too)
- **Most compatible with other stuff** (lighting apps, not just my own sender)
- Usually only 1 tile plugged in, the rest only get it over the links
- Fast enough for video (Bad Apple is 30 fps)
- Can't slow down the 1000 Hz key path
- Can't break the status monitor or the 1200 baud BOOTSEL reset that already live on the CDC port

### What has to be managed/controlled
- USB CDC (already used by the monitor)
- USB HID (keys, plus any lighting interface)
- The canvas and slicing it per tile
- Forwarding slices over the links (core 1)
- LED SPI paint

### Hardware locked stuff
- 30 SK9822 per tile, one frame is 128 bytes
- Inter-tile frames are at most 64 bytes, which is 59 bytes of `DATA`
- 9.375 Mbaud links, so a 64-byte frame is about 70 $\mu$s per hop
- RP2350 USB is full speed, about 1.2 MB/s theoretical but keep 0.5 MB/s as a buffer

### costs
- 12x10 RGB at 30 fps is 10.8 KB/s of pixels (3.6 KB/s if sent as gray8), plus 8 bytes of framing per frame
- Even 64 tiles of RGB at 30 fps would be around 170 KB/s
- So USB bandwidth is not the limit, pacing and the read loop are
- The source video is 30 fps, so going higher only duplicates frames

## Brainstorm

### how does the host talk to it?

|                      | how it works                                                         | why not                                                                  |
| -------------------- | -------------------------------------------------------------------- | ------------------------------------------------------------------------ |
| **CDC serial**       | own framed format over the CDC port that's already there             | nothing else speaks it, and it shares the port with the monitor          |
| **HID LampArray**    | the standard lighting interface (usage page `0x59`)                  | Windows only out of the box, thin on linux, 8 lamps per report           |
| **Vendor raw HID**   | own format over a raw HID interface (like QMK/VIA)                   | still a custom protocol, so no more compatible than CDC                  |
| **OpenRGB driver**   | host side only                                                       | not a device interface, it still needs one of the others under it        |

#### Linux support
- A kernel patch series, [HID: generic: add LampArray support via hid-lamparray helper](https://lkml.iu.edu/2602.2/07495.html), has been posted ([LWN](https://lwn.net/Articles/1092470/)). It registers a single-zone RGB LED, which is not enough for a per-key display
- Userspace can talk to LampArray through `hidraw` rn tho. [hid-rgb-ctl](https://docs.rs/hid-rgb-ctl/0.2.6/src/hid_rgb_ctl/lib.rs.html) does it
- [This](https://lkml.iu.edu/hypermail/linux/kernel/2403.3/11395.html) says OpenRGB uses hidraw for this.

### what does the host send?

#### canvas or per-tile slices
- The host doesn't know which tile is where, how they're rotated, or how many there are. The firmware does, from `COORD` and `HERE`
- With a canvas the host only describes a picture, and changing the arrangement only changes `w` and `h`

#### gray or RGB
- Bad Apple is mono, so gray8 is a third of the size and a tile's 30 pixels fit in one `DATA` frame
- The LEDs and LampArray are both RGB, so the canvas has to hold RGB anyway
- RGB slices are 90 bytes per tile, two `DATA` frames, about 140 $\mu$s of link time per tile per frame, nothing next to a 33 ms frame

### where does it run?

#### Gate cuts

##### USB on core 1
USB is interrupt and DMA driven on core 0 under embassy, moving it would cost more than it gains

##### Core 1 waits on core 0
Breaks the bounded worst pass of the link loop

#### Survivor
USB and slicing on core 0, core 1's cycle-planned link loop gets a slot to pick up slices

### who wins when both are talking?

|                                 | how it works                                                     | why not                                                          |
| ------------------------------- | ---------------------------------------------------------------- | ---------------------------------------------------------------- |
| **last writer wins + timeout**  | newest input takes over, ~1 s after it stops the other resumes   | two live inputs can flap                                         |
| **CDC always wins**             | CDC frames override LampArray until they stop                    | a forgotten sender blocks LampArray until the timeout            |
| **LampArray always wins**       | LampArray overrides CDC while autonomous mode is off             | Windows Dynamic Lighting can sit in the background and block CDC |
| **explicit mode command**       | host sends "take over" / "release"                               | another frame kind, and a crashed host leaves it stuck           |

LampArray's autonomous mode flag fits the tile's own key-displacement colouring either way: autonomous on means the tile paints its own effects and ignores both inputs.

Leaning last writer wins + timeout, not decided.

### things that bite

#### Monitor
`monitor_task` prints the status page whenever DTR is up, so the host would have to filter text out of the stream. Gone with the canvas on its own CDC port

#### 1200 baud
The host must never open the port at 1200

#### Tearing
Tiles update when their slice arrives, so for a moment the picture can be a frame out of step across a tile boundary. At 30 fps with sub-millisecond forwarding this is probably invisible

#### Audio sync
Streaming from the host keeps picture and sound on one clock. Playing from flash on the tiles would drift over a 3.6 minute song

### what's left
- Who wins, see above
- Does `CANVAS` need a "show now" latch, or is slicing and forwarding fast enough on its own
- ~~Where does the monitor suppression timeout live, and is 1 s right~~ no timeout, separate port
- LampArray lamp positions: derived from `COORD`/`HERE` plus the fixed per-tile layout, but the report format needs working out
- ~~RGB slices over the links: two `DATA` frames per tile as planned, or a bigger link frame. Each of the two needs enough in it for the tile to tell which half it has~~ two `PIXELS` halves, see forwarding
- Whether the composite device needs the lighting HID interface declared up front, like the pointing-submodule HID descriptors in [main topology](main-topology.md)



## Select

### host interface

| Criteria                                   | Weight | A: CDC only | B: LampArray only | C: Both, one canvas | D: Vendor raw HID |
| ------------------------------------------ | :----: | :---------: | :---------------: | :-----------------: | :---------------: |
| Works on linux with no extra software      |   9    |     10      |         4         |         10          |         9         |
| Works with other people's software         |   8    |      1      |        10         |         10          |         2         |
| Firmware effort (high = less)              |   6    |      9      |         4         |          3          |         7         |
| Good for video (whole frame per transfer)  |   5    |     10      |         6         |         10          |         8         |
| Doesn't fight the keys or the monitor      |   4    |      5      |         9         |          6          |         9         |
| **Weighted total**                         |        |     222     |        206        |       **262**       |        215        |

**Winner: C, both into one canvas (262/320, 81.9%)**

Both write into one RAM canvas on core 0, the logical w x h grid of colours. The canvas is always RGB888. Everything after that is shared: slice by tile position, hand the slices to core 1, forward over the links, paint.

The tile's own effects (key displacement colouring) are the fallback when neither is active.

#### CDC canvas stream
- What the Bad Apple player uses and the only thing that works on linux with no extra software
- A CDC frame replaces the whole canvas, ~~and valid `CANVAS` frames stop the status page until ~1 s of silence~~
- **Its own CDC port**, a second ACM in the composite device. The monitor and console keep the first one, so nothing has to go quiet, the host doesn't filter text out, and only the console port's 1200 baud does BOOTSEL

#### HID LampArray
- On its own HID interface so it never shares a report with the key data
- A lamp update writes the pixels for that lamp's position



### frame format

| Criteria                              | Weight | A: Per-tile slices | B: Canvas, gray8 only | C: Canvas, RGB888 + gray8 shorthand |
| ------------------------------------- | :----: | :----------------: | :-------------------: | :---------------------------------: |
| Host needs no layout knowledge        |   9    |         2          |          10           |                 10                  |
| Matches the LEDs and LampArray (RGB)  |   8    |         8          |           2           |                 10                  |
| Firmware effort (high = less)         |   5    |         9          |           7           |                  6                  |
| Size on the wire and the links        |   3    |         8          |          10           |                  6                  |
| **Weighted total**                    |        |        151         |          171          |               **218**               |

**Winner: C, canvas, RGB888 with a gray8 shorthand (218/250, 87.2%)**

#### CDC canvas frame
Same envelope as the [link frames](intertile-comms.md): sync, kind, counter, payload, CRC-16/IBM-3740 little endian over everything before it.

| field | bytes | notes |
| --- | --- | --- |
| sync | 1 | `0xA5` |
| kind | 1 | `0x10`, `CANVAS`. Link kinds use 1 to ~~8~~ 10 |
| counter | 1 | wraps, lets the tile drop a stale or repeated frame |
| w | 1 | canvas width in pixels |
| h | 1 | canvas height in pixels |
| format | 1 | `1` rgb888 (R, G, B per pixel), the normal one. `0` gray8, shorthand for mono content, expanded to R = G = B when it is written into the canvas |
| pixels | w x h x 3 or 1 | row-major, 0 is off |
| crc | 2 | CRC-16/IBM-3740, little endian |

12x10 rgb888 is 368 bytes on the wire, gray8 is 128.

##### Parsing
- Too big for the link `Parser` (`FRAME_MAX` is 64), so the USB side needs its own length rule: `8 + w x h x bpp`
- Resync by scanning for the next `0xA5` and checking the CRC, same as the link parser

##### Pacing
- No ACKs or flow control. The host paces itself, USB backpressure covers the rest, and the tile shows the newest frame and drops stale ones
- Gamma is applied by the host, so it can be tuned without reflashing. `BRIGHT_MAX` stays the firmware's cap

#### forwarding
Slices are always forwarded as RGB: a 6x5 tile is 90 bytes, so two ~~`DATA` frames per tile (59 bytes each)~~ `PIXELS` frames per tile. There is no need for a separate gray path on the links.

`PIXELS` is to id, seq, half (0 / 1), then RGB for 15 local keys from `half * 15`, 51 B of payload and 56 B on the wire, so it fits a 64 B slot and `FRAME_MAX` stays put. The tile keeps the newest seq and shows once both halves are in, a half from an older seq just gets thrown out. On 4 tiles that's 8 a video frame, ~480 $\mu$s of link time out of 33 ms, nothing.



### cores
- USB runs on core 0. Core 0 validates a `CANVAS` frame, updates the canvas, slices it per tile, and puts the slices in a single-producer single-consumer ring or double-buffered mailbox in RAM
- Core 1's cycle-planned link loop checks the mailbox once per pass and sends what is waiting. It never waits on core 0, so its worst pass stays bounded
- If the mailbox is full, drop the oldest frame, latest wins is right for video

USB on core 0, mailbox to core 1.



### build order
1. The shared canvas, slicing and forwarding, tested with a hardcoded pattern
2. The CDC input and a host sender
3. The LampArray descriptor and report handling

1 and 2 are in ~~hwtest~~ vo-fw behind the `console` feature, the hacky way (the canvas off the console port, not its own CDC yet). gray8 and rgb888 both work end to end, a rainbow sweep across all 4 tiles came out right first try


Back to [firmware index](index.md) · [intertile comms](intertile-comms.md) · [main topology](main-topology.md) · [log](log.md)
