import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mbkm/fitur/alat/galat_input.dart';
import 'package:mobile_mbkm/fitur/alat/ipv4.dart';
import 'package:mobile_mbkm/fitur/alat/vlsm/vlsm_logika.dart';

void main() {
  test('prefix minimal', () {
    expect(prefixMinimal(1), 30);
    expect(prefixMinimal(2), 30);
    expect(prefixMinimal(3), 29);
    expect(prefixMinimal(62), 26);
    expect(prefixMinimal(63), 25);
    expect(prefixMinimal(254), 24);
  });

  test('alokasi urut dari terbesar', () {
    final h = hitungVlsm('192.168.10.0/24', const [
      Kebutuhan('TU', '10'),
      Kebutuhan('Lab TKJ', '60'),
      Kebutuhan('Link', '2'),
      Kebutuhan('Guru', '25'),
    ]);
    expect(h.baris.map((b) => b.nama), ['Lab TKJ', 'Guru', 'TU', 'Link']);
    expect(h.baris.map((b) => b.teksNetwork), ['192.168.10.0/26', '192.168.10.64/27', '192.168.10.96/28', '192.168.10.112/30']);
    final lab = h.baris.first;
    expect(lab.hostTersedia, 62);
    expect(lab.mask, '255.255.255.192');
    expect(lab.rentang, '192.168.10.1 – 192.168.10.62');
    expect(keString(lab.bc), '192.168.10.63');
    expect(lab.sisa, 2);
    expect(h.terpakai, 64 + 32 + 16 + 4);
    expect(h.sisaInduk, 256 - 116);
  });

  test('tidak muat', () {
    expect(() => hitungVlsm('192.168.10.0/24', const [Kebutuhan('A', '200'), Kebutuhan('B', '100')]), throwsA(isA<GalatInput>()));
    expect(() => hitungVlsm('10.0.0.0/28', const [Kebutuhan('A', '20')]), throwsA(isA<GalatInput>()));
  });

  test('input tidak valid', () {
    expect(() => hitungVlsm('192.168.10.5/24', const [Kebutuhan('A', '10')]), throwsA(isA<GalatInput>()));
    expect(() => hitungVlsm('192.168.10.0', const [Kebutuhan('A', '10')]), throwsA(isA<GalatInput>()));
    expect(() => hitungVlsm('192.168.10.0/24', const []), throwsA(isA<GalatInput>()));
    expect(() => hitungVlsm('192.168.10.0/24', const [Kebutuhan('', '10')]), throwsA(isA<GalatInput>()));
    expect(() => hitungVlsm('192.168.10.0/24', const [Kebutuhan('A', '0')]), throwsA(isA<GalatInput>()));
    expect(() => hitungVlsm('192.168.10.0/24', const [Kebutuhan('A', 'sepuluh')]), throwsA(isA<GalatInput>()));
    expect(() => hitungVlsm('192.168.10.0/24', const [Kebutuhan('A', '5'), Kebutuhan('a', '5')]), throwsA(isA<GalatInput>()));
  });
}
