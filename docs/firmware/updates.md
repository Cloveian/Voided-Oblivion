# Firmware Updates

## Identify
every tile has to get new firmware, and rn that means a usb cable into every single one and `flash.fish all`. it should go through the one tile that's plugged in

### Relevant constraints
- Only the central is plugged into the host, the rest only get stuff over the links
- An image is ~~\~150 KB (hwtest) / ~76 KB (vo-fw)~~ ~173 KB (vo-fw with `console` + `bench`) today, and it's only going to grow
- Core 0 runs its code out of U3 (XIP), so U3 can't be erased or written while core 0 is running from it
- Core 1 is RAM only and never touches flash, so it keeps routing no matter what U3 is doing
- An interrupted update doesn't have to be survivable on its own, fixing a tile by hand in BOOTSEL is fine. a desktop app does all this eventually anyway

### Hardware locked stuff
- U3, W25Q128JV 16 MB on CS0, the one the boot ROM boots from
- U4, the same part on CS1 (GPIO19), R13 fitted so a warm reset doesn't select it
- A sector erase is ~45 ms, a 256 B page program ~0.5 ms
- 512 KB of RAM, ~40 KB used rn
- SHA-256 block on the RP2350

## Brainstorm

### where does the new image go while it comes in?

| | how | why not |
| --- | --- | --- |
| stage in RAM | collect it all, hash, then write U3 | caps the image at whatever RAM is free (~300-400 KB), it *will* outgrow that |
| stage in U4 | U4 erases in the background so nothing stalls, copy into U3 at the end | a whole copy step, and U4 is better kept for user storage |
| A/B on U3 | partition table, write the half that isn't running, reboot into it | the partition table setup, and core 0 stalls on every U3 write while still being a keyboard |
| **update mode** | the tile stops being a keyboard, both cores run purely from RAM, U3 gets overwritten straight off the links | the central's USB stack lives in flash, so the central can't do it to itself |

### the central

it's the one talking to the host over USB, and embassy-usb runs from flash. so it can't be in update mode and still receive the image.

but it doesn't need to. it forwards the image to everyone else first, and then updates itself through PICOBOOT (1200 baud -> BOOTSEL -> `picotool load`), which is what `flash.fish` already does

## Select

Update mode for every tile but the central, the central last through PICOBOOT.

- Update mode: on `UPDATE start` core 0 drops the executor, turns its interrupts off (every handler lives in flash) and jumps into a loop in RAM
    - it erases the image area of U3 (~2 s for 40 sectors, nothing else to do anyway), then programs pages as chunks come in off core 1 and acks every few
    - the ROM flash functions and the SHA-256 block both work from there
- first sector last. the boot block lives in it, so a tile that loses power or panics halfway has no valid image and the boot ROM drops it into BOOTSEL by itself. fixing it by hand is just `flash.fish`
- the RAM loop has to be truly flash free, checked in the asm the same way as core 1's `run` (nothing out of it but panic thunks)
- all tiles at once along the tree, then each one reports its ~~hash~~ CRC-32, missing chunks get sent again, and they reboot together so nobody sits on mixed versions
- ~~SHA-256~~ CRC-32 over the whole image. the SHA block wants its padding done in software and all of that would have to live in RAM too
    - it only has to catch transfer bugs, every frame already has its own CRC-16, and bitwise CRC-32 is ~30 ms for 150 KB with no table
- U4 stays free for user storage (keymaps, calibration, settings). writes there don't stall core 0, which matters while someone is typing
- host side: `update.py` for now, the steps are kept plain so the desktop app can do the same later: send the image, wait for every hash, reboot the central into BOOTSEL, load it

needs the [tree](intertile-comms.md#routing-a-tree) to stay put for the whole update, so the tree stops rebuilding on every scan first

### wire

`UPDATE` (14) is to id, op, offset u32, len, then up to 48 B of image (49 fit, 48 keeps it word aligned).

ops are start (offset = size, plus the central's id and a write flag, 0 = dry run), chunk, query, commit and abort. `UPDATE_ACK` (15) comes back up with the next offset it wants, a state (going / all in) and the CRC so far.

a chunk that isn't the next one in order just gets dropped, and the central sends a window of 16 again from the slowest tile's last ack (go back N). acks go every 16 chunks.

`to` can be `EVERYONE`, the router treats that as the whole tree for any by-id kind now, not just `t all`

### update.py

the pc does all the thinking and the central is just a pipe.

`RELAY` goes over USB: edge (0xFF = let core 1 route it, 0-3 = out that edge), link kind, payload.

the central sends it on as is, and every `UPDATE_ACK` for it comes back up as an `ACK` report.

all of it goes over raw HID instead of the console now (`host.rs`, one 64 B report each way a ms), so nothing needs a terminal.

the steps are all in python, and the desktop app can do the exact same thing later.

`./update.py vo-fw.uf2` does every tile, furthest first.

hops are a BFS over `GRID`'s x,y from the central, which is the same thing the COORD flood does when it builds the tree, so it never needs to go on the wire.

after each tile reboots it sends it an idle `QUERY` (the central's id as the data), and if the CRC of its own flash isn't the uf2's it stops before getting to the ones closer in.

the central goes last, `BOOTSEL` over HID then picotool.

`./update.py vo-fw.uf2 4` does just tile 4

`v` hashes whole 256 B pages, so it matches the uf2 byte for byte (picotool writes whole pages too)

**a tile in update mode never answers a scan,** so a `gr` while one is in there wipes the central's route to it, and `EVERYONE` doesn't reach it either (that only goes to children it learned from HERE).

found that the fun way ~~by bricking~~ by stranding tile 4 in a dry run.

`./update.py abort` sends ABORT out of every edge of the central, so it doesn't need a route

### measured

dry run (`up 2 512` in hwtest, nothing written): 512 KB in 2.4 s, **216 KB/s**, CRC matched, and the tile rebooted back into its old image. 150 KB would be ~0.7 s plus the erase

for real (`up 4 self w`, the central sends its own image out of U3, 160 KB): **1.36 s, ~117 KB/s** with the erase and page programs in it.

tile 4 came back up on the new image and its `v` (CRC of its own flash) matched the central's. did it twice, both fine *Yippee.*

through `update.py` (165 KB uf2): **2.6 s, ~62 KB/s** once each window went out in one USB write (one write per frame was 3.2 s, 51 KB/s). the rest is waiting on the ack's round trip through USB every window.

tile 4 went old -> new -> old over the link, and the full run (tile 4, then the central through picotool) came back with every CRC right

~~the rest is waiting on the ack's round trip~~ mostly wasn't. 2 windows in flight only got it to ~83 KB/s, and 4 was the same, so it was a ceiling somewhere else.

the central's key scan blocks ~320 $\mu$s a pass and the console only gets one 64 B USB packet in between, which is about a relay frame every ~550 $\mu$s. with `k off` on the central around each transfer:

| windows in flight | scan on | scan off | went back |
| --- | ---: | ---: | --- |
| 1 | 72 KB/s | 246 KB/s | 0 |
| 2 | 83 KB/s | **395 KB/s** | 0 |
| 4 | 82 KB/s | 39 KB/s | 36x with the scan off, the tile's rx slots overflow behind the page programs and every go back waits out `ACK_S` |

so `update.py` sends 2 windows and turns the central's keys off for the transfer, **162 KB in 0.41 s**.

~460 KB/s is about the most the tile can take (a page program every ~5 chunks plus the bitwise CRC), so that's nearly all of it *Yippee.*

then it moved to raw HID and got slow again on purpose lol.

one 48 B chunk per report and a report a ms is the ceiling: 175 KB in 3.75 s, 47 KB/s, 0 go backs.

keys on the whole time and no `k off` needed, still 2 windows in flight.

hwtest -> vo-fw on both, then back with vo-fw as the central, worked with `--check-last`, every CRC right.

a few seconds a tile is fine for something that happens this rarely

### what's left
- ~~chunk size and how many in flight before an ack, gets measured~~ 48 B, a window of 16, acks every 16. fast enough, not tuned
- ~~`update.py` sending a real `.bin` from the host~~ done, it reads the uf2 straight
- ~~furthest tiles first (one at a time, checked with `v`) or all at once~~ furthest first for now
- ~~2 windows in flight would hide the ack round trip, but the tile can't take frames while it's programming a page (~0.5 ms) so it needs measuring before it overflows the rx slots~~ 2 it is, 4 overflows (table above)
- ~~\~320 $\mu$s~~ ~164 $\mu$s now the settle is 4 $\mu$s, keys on is 142 KB/s
    - the key scan blocking the executor for ~320 $\mu$s caps everything coming in over USB on the central, `CANVAS` too, not just updates
    - yielding during the 15 $\mu$s settles instead of `block_for` would fix it for real, but it's the key latency path so it wants measuring first. `k off` is the hwtest workaround
    - measured on the `async-scan` branch: `update.py` with keys on 80 -> 327 KB/s, but a scan pass goes every ~400 -> ~550-800 $\mu$s idle and worst ~0.9 -> ~3.4 ms under full USB, cuz every await gives up a whole round of hwtest's other tasks (~45 $\mu$s)
    - USB polls every 1 ms anyway so idle is still under one poll, under load it's 1-3
    - ~~not merged, undecided~~ dropped, the scheduled 1 ms frame decides where the scan goes
- a multi hop chain relays through a middle tile at link rate, 2 windows might not have the same margin there
- ~~a build that changes COORD / HERE can't be checked tile by tile, a new leaf can't talk to its old parent. `update.py` would just stop after the first tile~~ `--check-last` skips the `v` after each one and checks them all once the central is new too
    - furthest first means every new tile is a leaf off the old tree, so the ones closer in still route without it
    - only tried on 2 tiles with a build that doesn't change anything, the middle of a chain needs a 3rd
- ~~`up` right after the central reboots sometimes doesn't see the other tiles till a `gr`~~ wasn't updates at all
    - the central's scan epoch started at 0 every boot so its first scan was epoch 1 again, and a tile still holding epoch 1 from its last life took the COORD as one it had already seen
    - random start now, 8/8 reboots see both (was 1/4)
- ~~whether update mode needs a timeout back to BOOTSEL if the central goes quiet halfway, or if a stuck tile is just a by hand fix too~~ **Decision:** timeout
    - 10 s of no `UPDATE` for it (counted from after the erase) and it does what ABORT does, a written one ends up in BOOTSEL, a dry run just reboots
    - a stalled dry run on tile 4 came back at 10.3 s both times
    - heads up, the USB port doesn't go away while a tile's in update mode, it just stops answering till the reboot

Back to [firmware index](index.md) · [intertile comms](intertile-comms.md) · [log](log.md)
