import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mbkm/fitur/alat/bandwidth/bandwidth_logika.dart';
import 'package:mobile_mbkm/fitur/alat/galat_input.dart';

void main() {
  test('konversi Mbps, MB/s, kbps', () {
    final a = konversiBw('8', SatuanBw.mbps);
    expect(a.kbps, 8000);
    expect(a.mbs, 1);
    expect(konversiBw('2', SatuanBw.mbs).mbps, 16);
    expect(konversiBw('512', SatuanBw.kbps).mbps, closeTo(0.512, 1e-9));
    expect(konversiBw('1,5', SatuanBw.mbps).kbps, 1500);
  });

  test('bagi rata PCQ + saran pcq-rate', () {
    final h = bagiPcq('50', '10');
    expect(h.jatahMbps, 5);
    expect(h.pcqRate, '5M');
    expect(h.skrip, contains('pcq-classifier=dst-address pcq-rate=5M'));
    expect(h.skrip, contains('target=192.168.10.0/24 queue=pcq-up/pcq-down max-limit=50M/50M'));
    expect(bagiPcq('10', '4').pcqRate, '2500k');
  });

  test('estimasi unduh + format durasi', () {
    // 900 MB, 10 Mbps x 90% = 9 Mbps -> 7200 Mb / 9 = 800 detik
    final h = estimasiUnduh('900', SatuanBerkas.mb, '10');
    expect(h.detik, 800);
    expect(h.teks, '00:13:20');
    // 1 GB = 1024 MB -> 8192 / 9 = 910.2 -> 911 detik
    expect(estimasiUnduh('1', SatuanBerkas.gb, '10').detik, 911);
    expect(formatDurasi(3661), '01:01:01');
    expect(formatDurasi(0), '00:00:00');
  });

  test('input tidak valid', () {
    expect(() => konversiBw('', SatuanBw.mbps), throwsA(isA<GalatInput>()));
    expect(() => konversiBw('-5', SatuanBw.mbps), throwsA(isA<GalatInput>()));
    expect(() => konversiBw('sepuluh', SatuanBw.kbps), throwsA(isA<GalatInput>()));
    expect(() => bagiPcq('50', '0'), throwsA(isA<GalatInput>()));
    expect(() => bagiPcq('50', '2.5'), throwsA(isA<GalatInput>()));
    expect(() => bagiPcq('50', '5', target: '192.168.10.5/24'), throwsA(isA<GalatInput>()));
    expect(() => estimasiUnduh('1', SatuanBerkas.gb, '0'), throwsA(isA<GalatInput>()));
    expect(() => formatDurasi(-1), throwsA(isA<GalatInput>()));
  });
}
