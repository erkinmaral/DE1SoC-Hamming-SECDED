# DE1-SoC Extended Hamming (16,11) SECDED

Hardware implementation of an Extended Hamming SECDED (Single Error Correction, Double Error Detection) codec on the DE1-SoC FPGA board (Intel Cyclone V).

## Project Overview

Takes 11 data bits, adds 5 parity bits to produce a 16-bit codeword. Detects and corrects single-bit errors, detects double-bit errors — entirely in hardware.

## Team

| GitHub | Role |
|--------|------|
| [@erkinmaral02](https://github.com/erkinmaral02) | Top module, error injector, UART TX, 7-seg driver |
| [@esibleksii](https://github.com/esibleksii) | Hamming encoder, debounce |
| [@asliytas](https://github.com/asliytas) | Syndrome calculator |
| [@aebulut2025](https://github.com/aebulut2025) | Error corrector, Hamming decoder |
| [@altinpinarelif](https://github.com/altinpinarelif) | Integration & testing |

## Repository Structure

```
rtl/                  SystemVerilog source files
  top.sv              Top-level module (DE1-SoC I/O mapping)
  hamming_encoder.sv  11-bit → 16-bit encoder
  hamming_decoder.sv  Extracts 11 data bits from corrected codeword
  syndrome_calc.sv    5-bit syndrome calculation
  error_corrector.sv  Single-bit correction, double-bit detection
  error_injector.sv   LFSR-based error injection (0/1/2 bit flips)
  debounce.sv         Button debounce + rising-edge detector
  seg7_driver.sv      4-bit → 7-segment display driver
  jtag_uart_tx.sv     UART TX (115200 8N1) over GPIO_0[0]

constraints/
  de1soc.qsf          Quartus pin assignments (Cyclone V 5CSEMA5F31C6N)
  de1soc.sdc          Timing constraints (50 MHz clock)
  de1soc.qpf          Quartus project file

python/
  uart_monitor.py     PC-side UART monitor — displays received codewords
  golden_model.py     Software Hamming decode for verification
  ber_measurement.py  BER measurement script
  start_monitor.ps1   Auto COM port detection launcher
```

## Board I/O

| Signal | Description |
|--------|-------------|
| SW[9:0] | Data input bits [9:0] |
| KEY[0] | Data input bit [10] (active-low) |
| KEY[1] | Send codeword via UART + latch error display |
| KEY[2] | Cycle error injection count (0→1→2→3→0) |
| KEY[3] | Reset (active-low) |
| LEDR[9:0] | Decoded output bits |
| HEX5-4 | Codeword upper byte |
| HEX3 | Syndrome (error position) |
| HEX2 | Error status (0=OK, 1=corrected, 2=detected) |
| HEX1-0 | Decoded data lower byte |
| GPIO_TX | UART TX output (GPIO_0 Pin 1) |

## Quick Start

### Program the FPGA
1. Start JTAG server: `Start-Process "C:\altera_lite\25.1std\quartus\bin64\jtagserver.exe"`
2. Open Programmer, Auto Detect → select `5CSEMA5` → load `output_files/de1soc.sof` → Start

### UART Monitor
Connect USB-TTL converter: GPIO_0 Pin 1 → RX, GPIO_0 Pin 12 → GND
```powershell
cd python
.\start_monitor.ps1
```

## How It Works

1. **Encode**: 11 data bits → 16-bit codeword with 4 Hamming parity bits + 1 overall parity (p0)
2. **Inject**: LFSR flips 0, 1, or 2 random bits to simulate channel noise
3. **Syndrome**: Recompute parity checks → 5-bit syndrome points to error position
4. **Correct**: Flip bit at syndrome position (1-bit error) or flag uncorrectable (2-bit error)
5. **Decode**: Extract original 11 data bits from corrected codeword
