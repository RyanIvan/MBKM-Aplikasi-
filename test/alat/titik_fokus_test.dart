import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mbkm/fitur/alat/galat_input.dart';
import 'package:mobile_mbkm/fitur/alat/titik_fokus/titik_fokus_logika.dart';

void main() {
  test('titik fokus wajan 60 cm, dalam 15 cm', () {
    final h = hitungFokus('60', '15');
    expect(h.fokus, closeTo(15, 1e-9));
    expect(h.jarakDariBibir, closeTo(0, 1e-9));
    final h2 = hitungFokus('40', '5');
    expect(h2.fokus, closeTo(20, 1e-9));
    expect(h2.jarakDariBibir, closeTo(15, 1e-9));
    expect(h2.posisiAdapter, contains('di atas bibir'));
    expect(hitungFokus('80,5', '30').fokus, closeTo(80.5 * 80.5 / 480, 1e-9));
  });

  test('frekuensi channel dan FSPL', () {
    expect(frekuensiChannel(1), 2412);
    expect(frekuensiChannel(6), 2437);
    expect(frekuensiChannel(13), 2472);
    expect(frekuensiChannel(14), 2484);
    // 1 km, 2437 MHz -> 0 + 67.737 + 32.44
    expect(fspl(1, 2437), closeTo(100.18, 0.01));
  });

  test('link budget + kategori', () {
    final l = hitungLink(jarakKm: '1', channel: 6, dayaDbm: '20', gainTx: '15', gainRx: '15');
    expect(l.sinyal, closeTo(-50.18, 0.01));
    expect(l.kategori, Kategori.sangatBaik);
    expect(kategoriSinyal(-70), Kategori.baik);
    expect(kategoriSinyal(-80), Kategori.lemah);
    expect(kategoriSinyal(-90), Kategori.putus);
  });

  test('input tidak valid', () {
    expect(() => hitungFokus('', '10'), throwsA(isA<GalatInput>()));
    expect(() => hitungFokus('60', '0'), throwsA(isA<GalatInput>()));
    expect(() => hitungFokus('20', '30'), throwsA(isA<GalatInput>()));
    expect(() => hitungFokus('enam puluh', '10'), throwsA(isA<GalatInput>()));
    expect(() => frekuensiChannel(15), throwsA(isA<GalatInput>()));
    expect(() => hitungLink(jarakKm: '0', channel: 1, dayaDbm: '20', gainTx: '15', gainRx: '15'), throwsA(isA<GalatInput>()));
    expect(() => hitungLink(jarakKm: '1', channel: 1, dayaDbm: '100', gainTx: '15', gainRx: '15'), throwsA(isA<GalatInput>()));
  });
}
