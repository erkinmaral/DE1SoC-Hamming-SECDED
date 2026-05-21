"""
BER vs SNR Olcumu
Yol A: Python simülasyonu (BPSK + AWGN + Hamming)
Yol B: PlutoSDR loopback (opsiyonel)
"""

import numpy as np
import matplotlib.pyplot as plt
from golden_model import hamming_encode, hamming_decode


def bpsk_modulate(bits):
    """Bit dizisi -> BPSK semboller (+1 / -1)"""
    return 1.0 - 2.0 * np.array(bits, dtype=float)


def awgn_channel(signal, snr_db):
    """AWGN kanal modeli"""
    snr_linear = 10 ** (snr_db / 10.0)
    noise_power = 0.5 / snr_linear   # σ² = N0/2, standart Eb/N0 tanımı
    noise = np.sqrt(noise_power) * np.random.randn(len(signal))
    return signal + noise


def bpsk_demodulate(signal):
    """Hard decision: pozitif->0, negatif->1"""
    return (signal < 0).astype(int)


def measure_ber_coded(snr_db, num_frames=10000):
    """Hamming kodlu BER olcumu"""
    total_bits = 0
    error_bits = 0

    for _ in range(num_frames):
        data = np.random.randint(0, 2048)
        codeword = hamming_encode(data)

        tx_bits = [(codeword >> i) & 1 for i in range(16)]
        tx_signal = bpsk_modulate(tx_bits)
        rx_signal = awgn_channel(tx_signal, snr_db)
        rx_bits = bpsk_demodulate(rx_signal)

        received = 0
        for i in range(16):
            received |= (int(rx_bits[i]) << i)

        decoded, status, _ = hamming_decode(received)

        original_bits = [(data >> i) & 1 for i in range(11)]
        decoded_bits = [(decoded >> i) & 1 for i in range(11)]
        for o, d in zip(original_bits, decoded_bits):
            total_bits += 1
            if o != d:
                error_bits += 1

    return error_bits / total_bits if total_bits > 0 else 0


def measure_ber_uncoded(snr_db, num_frames=10000):
    """Kodsuz (raw BPSK) BER olcumu"""
    total_bits = 0
    error_bits = 0

    for _ in range(num_frames):
        data = np.random.randint(0, 2048)
        tx_bits = [(data >> i) & 1 for i in range(11)]
        tx_signal = bpsk_modulate(tx_bits)
        rx_signal = awgn_channel(tx_signal, snr_db)
        rx_bits = bpsk_demodulate(rx_signal)

        for o, r in zip(tx_bits, rx_bits):
            total_bits += 1
            if o != int(r):
                error_bits += 1

    return error_bits / total_bits if total_bits > 0 else 0


def theoretical_bpsk_ber(snr_db):
    """Teorik BPSK BER = Q(sqrt(2*Eb/N0))"""
    from scipy.special import erfc
    snr_linear = 10 ** (snr_db / 10.0)
    return 0.5 * erfc(np.sqrt(snr_linear))


def run_ber_sweep():
    """BER vs SNR sweep"""
    snr_range = np.arange(-2, 14, 1)
    num_frames = 20000

    ber_uncoded = []
    ber_coded = []
    ber_theory = []

    print("SNR (dB) | BER Uncoded | BER Coded   | Coding Gain")
    print("-" * 55)

    for snr in snr_range:
        bu = measure_ber_uncoded(snr, num_frames)
        bc = measure_ber_coded(snr, num_frames)
        bt = theoretical_bpsk_ber(snr)

        ber_uncoded.append(max(bu, 1e-7))
        ber_coded.append(max(bc, 1e-7))
        ber_theory.append(max(bt, 1e-7))

        gain = "-" if bc == 0 or bu == 0 else f"{10*np.log10(bu/bc):.1f} dB"
        print(f"  {snr:+5.1f}   | {bu:.6f}    | {bc:.6f}    | {gain}")

    # --- Grafik ---
    plt.figure(figsize=(10, 7))
    plt.semilogy(snr_range, ber_theory, 'k--', linewidth=1.5, label='Teorik BPSK')
    plt.semilogy(snr_range, ber_uncoded, 'r-o', markersize=5, label='Uncoded BPSK (sim)')
    plt.semilogy(snr_range, ber_coded, 'b-s', markersize=5, label='Hamming (16,11) + BPSK')

    plt.xlabel('Eb/N0 (dB)', fontsize=12)
    plt.ylabel('Bit Error Rate (BER)', fontsize=12)
    plt.title('BER vs SNR — Extended Hamming (16,11) SECDED', fontsize=14)
    plt.legend(fontsize=11)
    plt.grid(True, which='both', alpha=0.3)
    plt.ylim([1e-6, 1])
    plt.xlim([-2, 13])

    # Coding gain ok isareti
    target_ber = 1e-4
    for i, b in enumerate(ber_uncoded):
        if b <= target_ber:
            snr_uncoded = snr_range[i]
            break
    for i, b in enumerate(ber_coded):
        if b <= target_ber:
            snr_coded = snr_range[i]
            break

    if 'snr_uncoded' in dir() and 'snr_coded' in dir():
        gain = snr_uncoded - snr_coded
        plt.annotate(f'Coding Gain ≈ {gain:.1f} dB\n@ BER=10⁻⁴',
                     xy=(snr_coded, target_ber), fontsize=10,
                     xytext=(snr_coded + 2, target_ber * 10),
                     arrowprops=dict(arrowstyle='->', color='green'),
                     color='green', fontweight='bold')

    plt.tight_layout()
    plt.savefig('ber_vs_snr.png', dpi=200)
    plt.savefig('ber_vs_snr.pdf')
    print(f"\nGrafik kaydedildi: ber_vs_snr.png / .pdf")
    plt.show()


# =========================================================
# Yol B: PlutoSDR Loopback (opsiyonel)
# =========================================================
def run_plutosdr_test():
    """PlutoSDR ile gercek kanal testi"""
    try:
        import adi
        import serial
    except ImportError:
        print("PlutoSDR testi icin 'pyadi-iio' ve 'pyserial' gerekli:")
        print("  pip install pyadi-iio pyserial")
        return

    # UART baglantisi (DE1-SoC -> USB-TTL -> PC)
    ser = serial.Serial('COM3', 115200, timeout=1)

    # PlutoSDR baglantisi
    sdr = adi.Pluto("ip:192.168.2.1")
    sdr.sample_rate = int(1e6)
    sdr.tx_lo = int(433e6)
    sdr.rx_lo = int(433e6)
    sdr.tx_rf_bandwidth = int(1e6)
    sdr.rx_rf_bandwidth = int(1e6)
    sdr.gain_control_mode_chan0 = "manual"

    gains = [0, -5, -10, -15, -20, -25, -30]
    ber_results = []

    for gain in gains:
        sdr.tx_hardwaregain_chan0 = gain
        sdr.rx_hardwaregain_chan0 = 30
        errors = 0
        total = 0

        for _ in range(500):
            # FPGA'dan 2 byte oku (16-bit codeword)
            raw = ser.read(2)
            if len(raw) < 2:
                continue
            codeword = raw[0] | (raw[1] << 8)
            original_data = 0
            for i, pos in enumerate([3, 5, 6, 7, 9, 10, 11, 12, 13, 14, 15]):
                original_data |= (((codeword >> pos) & 1) << i)

            # BPSK modulation
            bits = [(codeword >> i) & 1 for i in range(16)]
            samples = np.array([1.0 - 2.0 * b for b in bits], dtype=np.complex64) * 2**14
            # Oversample
            samples = np.repeat(samples, 64)

            # TX/RX
            sdr.tx(samples)
            rx = sdr.rx()
            sdr.tx_destroy_buffer()

            # Basit demodulasyon (her 64 sample'in ortalamasini al)
            rx_real = np.real(rx[:16*64]).reshape(16, 64).mean(axis=1)
            rx_bits = (rx_real < 0).astype(int)

            received = 0
            for i in range(16):
                received |= (int(rx_bits[i]) << i)

            decoded, status, _ = hamming_decode(received)

            for i in range(11):
                total += 1
                if ((original_data >> i) & 1) != ((decoded >> i) & 1):
                    errors += 1

        ber = errors / total if total > 0 else 0
        ber_results.append(ber)
        print(f"Gain={gain:+3d} dBm  BER={ber:.6f}  ({errors}/{total})")

    ser.close()

    plt.figure(figsize=(8, 5))
    plt.semilogy(gains, ber_results, 'g-^', markersize=8, label='PlutoSDR Loopback')
    plt.xlabel('TX Gain (dB)')
    plt.ylabel('BER')
    plt.title('BER vs TX Gain — PlutoSDR Loopback')
    plt.legend()
    plt.grid(True, which='both', alpha=0.3)
    plt.savefig('ber_plutosdr.png', dpi=200)
    plt.show()


if __name__ == "__main__":
    print("=" * 60)
    print("  Hamming (16,11) SECDED — BER Olcum Araci")
    print("=" * 60)
    print("\n[1] Python Simulasyonu (Yol A)")
    print("[2] PlutoSDR Loopback (Yol B)")
    print()

    choice = input("Secim (1/2): ").strip()
    if choice == "2":
        run_plutosdr_test()
    else:
        run_ber_sweep()
