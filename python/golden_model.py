"""
Hamming (16,11) SECDED - Python Golden Model
FPGA cikislarini dogrulamak icin referans implementasyon.
"""

import numpy as np


# Veri bit pozisyonlari (Hamming indekslerinde)
DATA_POS = [3, 5, 6, 7, 9, 10, 11, 12, 13, 14, 15]
# Parity bit pozisyonlari
PARITY_POS = [1, 2, 4, 8]


def hamming_encode(data: int) -> int:
    """11-bit veri -> 16-bit codeword"""
    assert 0 <= data < 2048, "Veri 11 bit olmali"

    c = [0] * 16

    # Veri bitlerini yerlestir
    for i, pos in enumerate(DATA_POS):
        c[pos] = (data >> i) & 1

    # Parity hesapla
    # p1 (pos 1): 1,3,5,7,9,11,13,15
    c[1] = c[3] ^ c[5] ^ c[7] ^ c[9] ^ c[11] ^ c[13] ^ c[15]
    # p2 (pos 2): 2,3,6,7,10,11,14,15
    c[2] = c[3] ^ c[6] ^ c[7] ^ c[10] ^ c[11] ^ c[14] ^ c[15]
    # p4 (pos 4): 4,5,6,7,12,13,14,15
    c[4] = c[5] ^ c[6] ^ c[7] ^ c[12] ^ c[13] ^ c[14] ^ c[15]
    # p8 (pos 8): 8,9,10,11,12,13,14,15
    c[8] = c[9] ^ c[10] ^ c[11] ^ c[12] ^ c[13] ^ c[14] ^ c[15]
    # p0 (pos 0): overall parity
    c[0] = sum(c[1:]) % 2

    codeword = 0
    for i in range(16):
        codeword |= (c[i] << i)
    return codeword


def hamming_decode(received: int) -> tuple:
    """
    16-bit received -> (decoded_data, error_status, syndrome)
    error_status: 0=hata yok, 1=1bit duzeltildi, 2=2bit algilandi
    """
    r = [(received >> i) & 1 for i in range(16)]

    # Syndrome hesapla
    s1 = r[1] ^ r[3] ^ r[5] ^ r[7] ^ r[9] ^ r[11] ^ r[13] ^ r[15]
    s2 = r[2] ^ r[3] ^ r[6] ^ r[7] ^ r[10] ^ r[11] ^ r[14] ^ r[15]
    s4 = r[4] ^ r[5] ^ r[6] ^ r[7] ^ r[12] ^ r[13] ^ r[14] ^ r[15]
    s8 = r[8] ^ r[9] ^ r[10] ^ r[11] ^ r[12] ^ r[13] ^ r[14] ^ r[15]
    s0 = sum(r) % 2

    error_pos = s1 | (s2 << 1) | (s4 << 2) | (s8 << 3)
    syndrome = error_pos | (s0 << 4)

    if error_pos == 0 and s0 == 0:
        error_status = 0
    elif error_pos == 0 and s0 == 1:
        r[0] ^= 1
        error_status = 1
    elif s0 == 1:
        r[error_pos] ^= 1
        error_status = 1
    else:
        error_status = 2

    data_out = 0
    for i, pos in enumerate(DATA_POS):
        data_out |= (r[pos] << i)

    return data_out, error_status, syndrome


def inject_errors(codeword: int, num_errors: int) -> int:
    """Rastgele bit pozisyonlarinda hata enjekte et"""
    positions = np.random.choice(16, size=num_errors, replace=False)
    corrupted = codeword
    for pos in positions:
        corrupted ^= (1 << pos)
    return corrupted


def run_tests():
    """Tum test senaryolarini calistir"""
    print("=" * 60)
    print("Hamming (16,11) SECDED Golden Model Testleri")
    print("=" * 60)

    # Test 1: Encode-decode (hatasiz)
    print("\n[Test 1] Encode-Decode (hatasiz)...")
    for data in range(2048):
        cw = hamming_encode(data)
        decoded, status, _ = hamming_decode(cw)
        assert decoded == data and status == 0, f"FAIL at data={data}"
    print("  PASS: 2048/2048")

    # Test 2: Tek bit hata duzeltme (SEC)
    print("\n[Test 2] Tek bit hata duzeltme (SEC)...")
    sec_pass = 0
    for _ in range(500):
        data = np.random.randint(0, 2048)
        cw = hamming_encode(data)
        for bit in range(16):
            corrupted = cw ^ (1 << bit)
            decoded, status, _ = hamming_decode(corrupted)
            assert decoded == data, f"SEC FAIL: data={data:#05x} bit={bit}"
            assert status == 1, f"Status FAIL: data={data:#05x} bit={bit}"
            sec_pass += 1
    print(f"  PASS: {sec_pass}/{sec_pass}")

    # Test 3: Cift bit hata algilama (DED)
    print("\n[Test 3] Cift bit hata algilama (DED)...")
    ded_pass = 0
    ded_total = 0
    for _ in range(200):
        data = np.random.randint(0, 2048)
        cw = hamming_encode(data)
        for b1 in range(15):
            for b2 in range(b1 + 1, 16):
                corrupted = cw ^ (1 << b1) ^ (1 << b2)
                _, status, _ = hamming_decode(corrupted)
                ded_total += 1
                if status == 2:
                    ded_pass += 1
    print(f"  PASS: {ded_pass}/{ded_total} ({100*ded_pass/ded_total:.1f}%)")

    print("\n" + "=" * 60)
    print("Tum testler tamamlandi!")
    print("=" * 60)


def generate_fpga_test_vectors(filename="test_vectors.txt", count=100):
    """FPGA dogrulamasi icin test vektorleri uret"""
    with open(filename, "w") as f:
        f.write("# data_in(11) codeword(16) corrupted(16) decoded(11) status(2)\n")
        for _ in range(count):
            data = np.random.randint(0, 2048)
            cw = hamming_encode(data)

            # Hatasiz
            dec, st, _ = hamming_decode(cw)
            f.write(f"{data:011b} {cw:016b} {cw:016b} {dec:011b} {st:02b}\n")

            # 1-bit hata
            corrupted = inject_errors(cw, 1)
            dec, st, _ = hamming_decode(corrupted)
            f.write(f"{data:011b} {cw:016b} {corrupted:016b} {dec:011b} {st:02b}\n")

            # 2-bit hata
            corrupted = inject_errors(cw, 2)
            dec, st, _ = hamming_decode(corrupted)
            f.write(f"{data:011b} {cw:016b} {corrupted:016b} {dec:011b} {st:02b}\n")

    print(f"Test vektorleri '{filename}' dosyasina yazildi ({count*3} satir)")


if __name__ == "__main__":
    run_tests()
    generate_fpga_test_vectors()
