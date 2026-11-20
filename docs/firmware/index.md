# Firmware

The hardware is done and ordered, now i need to think about firmware topology

| page                                  | What it about                                                                                                                                              |
| ------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [pin map](pin-map.md)                 | every GPIO, what it's wired to, and what firmware needs to know about it                                                                                   |
| [truth table](truth-table.md)         | what each electrical state actually means. Start with these two: they should mean not having to read forty pages of power design to write correct firmware |
| [naming](naming.md)                   | naming conventions                                                                                                                                         |
| [platform](platform.md)               | language, SDK, USB and PD stacks.                                                                                                                          |
| [main topology](main-topology.md)     | roles, cores, flash, USB, power: everything that isn't inter-tile                                                                                          |
| [intertile comms](intertile-comms.md) | tile-to-tile links, scheduling, baud                                                                                                                       |
| [rgb streaming](rgb-streaming.md)     | putting video / lighting on the LEDs over USB                                                                                                              |
| [updates](updates.md)                 | new firmware to every tile through the one plugged in                                                                                                      |
| [log](log.md)                         | dated, newest-on-top, same as the [schematic build log](../build-log.md)                                                                        |


Back to [main index](../index.md)
