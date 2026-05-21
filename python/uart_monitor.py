"""
UART Monitor — DE1-SoC'tan gelen Hamming codeword'leri PC'de göster.

Baglanti:
  DE1-SoC GPIO_0[0] (TX) -> CP2102 RX
  DE1-SoC GND            -> CP2102 GND
  CP2102 USB             -> PC

Kullanim:
  pip install pyserial
  python uart_monitor.py          (varsayilan COM3)
  python uart_monitor.py COM5     (baska port)
"""

import sys
import serial
import time
from golden_model import hamming_decode

# --- Ayarlar ---
PORT      = sys.argv[1] if len(sys.argv) > 1 else "COM3"
BAUDRATE  = 115200
STATUS    = {0: "OK              ", 1: "1-bit corrected ", 2: "2-bit ERROR     "}

def decode_and_print(codeword: int, frame: int):
    decoded, status, syndrome = hamming_decode(codeword)
    error_pos = syndrome & 0xF   # alt 4 bit = hata pozisyonu
    s0        = (syndrome >> 4) & 1

    if status == 0:
        pos_str = "-       "
    elif status == 1:
        pos_str = f"{error_pos:04b} ({error_pos:2d})"
    else:
        pos_str = "? (2-bit, position unknown)"

    print(f"[{frame:04d}] "
          f"CW: {codeword:016b} (0x{codeword:04X})  "
          f"Decoded: {decoded:011b} ({decoded:4d})  "
          f"p0={s0}  Hata Pos: {pos_str}  "
          f"Status: {STATUS.get(status, '?')}")

def main():
    print(f"Port: {PORT}  Baud: {BAUDRATE}")
    print("Press KEY[1] on DE1-SoC to send codeword.")
    print("-" * 80)

    try:
        ser = serial.Serial(PORT, BAUDRATE, timeout=2)
    except serial.SerialException as e:
        print(f"Hata: {e}")
        print("Aygit Yoneticisi'nden COM port numarasini kontrol et.")
        return

    frame = 0
    buf   = bytearray()

    try:
        while True:
            data = ser.read(1)
            if not data:
                continue

            buf.extend(data)

            # Her 2 byte = 1 codeword (MSB once geliyor: [15:8] sonra [7:0])
            if len(buf) >= 2:
                high, low = buf[0], buf[1]
                codeword  = low | (high << 8)
                buf       = buf[2:]
                frame    += 1
                decode_and_print(codeword, frame)

    except KeyboardInterrupt:
        print(f"\n{frame} frame alindi. Cikiliyor...")
    finally:
        ser.close()

if __name__ == "__main__":
    main()
