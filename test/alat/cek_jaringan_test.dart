import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mbkm/fitur/alat/cek_jaringan/cek_jaringan_logika.dart';
import 'package:mobile_mbkm/fitur/alat/galat_input.dart';

void main() {
  test('satu jaringan dan gateway benar', () {
    final h = cekJaringan(ipA: '192.168.1.10', prefixA: '24', ipB: '192.168.1.20', prefixB: '255.255.255.0', gateway: '192.168.1.1');
    expect(h.satuJaringan, isTrue);
    expect(h.aman, isTrue);
    expect(h.saran, isEmpty);
    expect(h.netA, '192.168.1.0/24');
  });

  test('beda jaringan kasih saran ubah ke 192.168.1.x/24', () {
    final h = cekJaringan(ipA: '192.168.1.10', prefixA: '24', ipB: '192.168.2.20', prefixB: '24');
    expect(h.satuJaringan, isFalse);
    expect(h.aman, isFalse);
    expect(h.saran.join(), contains('192.168.1.x/24'));
  });

  test('IP bentrok, alamat broadcast, gateway di luar jaringan', () {
    final h = cekJaringan(ipA: '10.0.0.5', prefixA: '/24', ipB: '10.0.0.5', prefixB: '24', gateway: '10.0.1.1');
    expect(h.satuJaringan, isTrue);
    expect(h.poin.any((p) => !p.ok && p.teks.contains('bentrok')), isTrue);
    expect(h.poin.any((p) => !p.ok && p.teks.contains('di luar jaringan')), isTrue);
    expect(h.saran.any((s) => s.contains('10.0.0.1')), isTrue);

    final bc = cekJaringan(ipA: '10.0.0.255', prefixA: '24', ipB: '10.0.0.2', prefixB: '24', gateway: '10.0.0.0');
    expect(bc.poin.where((p) => !p.ok).length, greaterThanOrEqualTo(2));
  });

  test('prefix beda tetap ketahuan', () {
    final h = cekJaringan(ipA: '172.16.0.10', prefixA: '16', ipB: '172.16.0.20', prefixB: '24');
    expect(h.satuJaringan, isFalse);
    expect(h.saran.join(), contains('/16'));
  });

  test('input tidak valid', () {
    expect(() => cekJaringan(ipA: '192.168.1', prefixA: '24', ipB: '192.168.1.2', prefixB: '24'), throwsA(isA<GalatInput>()));
    expect(() => cekJaringan(ipA: '192.168.1.1', prefixA: '33', ipB: '192.168.1.2', prefixB: '24'), throwsA(isA<GalatInput>()));
    expect(() => cekJaringan(ipA: '192.168.1.1', prefixA: '32', ipB: '192.168.1.2', prefixB: '24'), throwsA(isA<GalatInput>()));
    expect(() => cekJaringan(ipA: '192.168.1.1', prefixA: '24', ipB: '', prefixB: '24'), throwsA(isA<GalatInput>()));
    expect(() => cekJaringan(ipA: '192.168.1.1', prefixA: '24', ipB: '192.168.1.2', prefixB: '24', gateway: 'router'), throwsA(isA<GalatInput>()));
  });
}
