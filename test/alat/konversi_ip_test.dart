import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mbkm/fitur/alat/galat_input.dart';
import 'package:mobile_mbkm/fitur/alat/konversi_ip/konversi_ip_logika.dart';

void main() {
  test('desimal ke biner + kelas C privat', () {
    final h = dariDesimal('192.168.1.10');
    expect(h.biner, '11000000.10101000.00000001.00001010');
    expect(h.kelas, 'C');
    expect(h.jenis, 'Privat');
    expect(h.maskDefault, '255.255.255.0');
  });

  test('biner ke desimal, pakai titik atau nyambung', () {
    expect(dariBiner('00001010.00000000.00000000.00000001').desimal, '10.0.0.1');
    expect(dariBiner('10101100 00010000 00000000 00000001'.replaceAll(' ', '')).desimal, '172.16.0.1');
  });

  test('jenis: loopback, APIPA, multicast, publik', () {
    expect(dariDesimal('127.0.0.1').jenis, 'Loopback');
    expect(dariDesimal('169.254.10.5').jenis, 'APIPA');
    final m = dariDesimal('224.0.0.5');
    expect(m.jenis, 'Multicast');
    expect(m.kelas, 'D');
    expect(m.maskDefault, isNull);
    final p = dariDesimal('8.8.8.8');
    expect(p.jenis, 'Publik');
    expect(p.kelas, 'A');
    expect(dariDesimal('172.32.0.1').kelas, 'B');
    expect(dariDesimal('250.1.1.1').kelas, 'E');
  });

  test('input tidak valid', () {
    expect(() => dariDesimal(''), throwsA(isA<GalatInput>()));
    expect(() => dariDesimal('192.168.1.256'), throwsA(isA<GalatInput>()));
    expect(() => dariBiner('11000000.10101000.00000001'), throwsA(isA<GalatInput>()));
    expect(() => dariBiner('11000000.10101000.00000001.1010'), throwsA(isA<GalatInput>()));
    expect(() => dariBiner('11000000.10101000.00000001.0000102'), throwsA(isA<GalatInput>()));
  });
}
