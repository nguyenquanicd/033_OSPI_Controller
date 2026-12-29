# Waveforms of the ten tests with the highest risk

Each file is a VCD window of one specification test, compressed with gzip. The tests ran with Icarus Verilog, `PARA_SPI_MODE = 2`, configuration `def`, seed 1 and clock set 0; TEST-001 is part 0. No check failed up to the end of a window. The purpose and the checks of each test are in its header in `verification/tests/tb_ospi.sv` or `tb_ospi_safety.svh`.

| File | Test | Target | Window, us | Event, us | Event | What to look at | sha256, first 16 digits |
|---|---|---|---|---|---|---|---|
| [TEST-001.vcd.gz](TEST-001.vcd.gz) | XIP reads in every SDR format | 0 | 2.989 to 8.989 | 5.989 | first read beat that waits for RREADY | `axi_r*` stay stable while `axi_rready` is 0; the bytes on `spi_io_i` come back in order | `f696d80a75ed76f1` |
| [TEST-003.vcd.gz](TEST-003.vcd.gz) | Flash program through APB | 0 | 68.302 to 83.302 | 80.302 | flash starts its first program | opcode 02h family after WREN, `irq` after CS rises, status polls | `29adda08adcc78b9` |
| [TEST-008.vcd.gz](TEST-008.vcd.gz) | Role change and shared pads | 0 | 24.485 to 30.485 | 26.485 | write of CTRL while a flash command runs | the write does not end the command; `spi_cs_n` stays low and `spi_io_oe` keeps its owner | `187476da76e90ee7` |
| [TEST-011.vcd.gz](TEST-011.vcd.gz) | Arbitration of XIP and commands | 0 | 439.182 to 446.182 | 440.182 | XIP and indirect request wait at the arbiter together | `arb_xip_ready` and `arb_cmd_ready` alternate; one CS low period for each | `6436d291f2bc98de` |
| [TEST-018.vcd.gz](TEST-018.vcd.gz) | 8D-8D-8D commands | 0 | 0.001 to 4.781 | 1.781 | first DQS edge of the first 8D read | `spi_dqs` edges and one byte per edge on `spi_io_i`; `spi_io_oe` is 0 in the data phase | `3b97b1f3cbcdaf02` |
| [TEST-019.vcd.gz](TEST-019.vcd.gz) | 8D-8D-8D XIP | 0 | 0.645 to 6.645 | 2.645 | RREADY low while DQS is high | `spi_sclk` pauses LOW while the FIFO is full; no byte is lost | `870a4821bb877af7` |
| [TEST-020.vcd.gz](TEST-020.vcd.gz) | Build limits, illegal octal commands and 8D errors | 0 | 21.215 to 29.715 | 21.715 | 8D read command without a strobe | `spi_dqs` stays 0, CS rises, then a clean read | `7010b4b7c81e5c00` |
| [TEST-023.vcd.gz](TEST-023.vcd.gz) | FIFO word faults | 2 | 0.001 to 3.335 | 1.335 | alarm after the first damaged FIFO word | `safety_alarm_p` and `safety_alarm_n` change together, `axi_rresp` or `apb_pslverr` | `e2edba2dff10df67` |
| [TEST-025.vcd.gz](TEST-025.vcd.gz) | Lockstep regions | 2 | 11.270 to 14.770 | 11.770 | alarm during a read, state flop flipped | `fail_stop`, `spi_cs_n` and `spi_io_oe` release after the alarm | `e2d2dfc8f1ab0295` |
| [TEST-029.vcd.gz](TEST-029.vcd.gz) | Bus codes and held APB address | 2 | 123.910 to 125.210 | 124.210 | held APB address differs from the bus | `held_paddr_bad`, `apb_pready` one cycle later, `alarm_status` bit 15 | `d352a5256780bd80` |

"Target" is `PARA_ASIL_TARGET`. The signals are those of module `wave_dump` in `verification/tests/wave_dump.sv`: APB, AXI read channel, pads, target pads, interrupt, arbiter and alarms.

Make the files again:

```powershell
sh verification/tests/run_waves.sh
```

Review state: the waveforms are not reviewed by an engineer yet.
