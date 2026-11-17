import 'dart:math';

import '../galat_input.dart';

class HasilFokus {
  final double fokus; // cm, diukur dari dasar tengah wajan
  final double jarakDariBibir; // + di atas bibir, - masih di dalam wajan

  const HasilFokus(this.fokus, this.jarakDariBibir);

  String get posisiAdapter {
    final j = jarakDariBibir.abs().toStringAsFixed(1);
    if (jarakDariBibir.abs() < 0.05) return 'Adapter pas sejajar bibir wajan.';
    return jarakDariBibir > 0
        ? 'Ujung adapter $j cm di atas bibir wajan (atau ${fokus.toStringAsFixed(1)} cm dari dasar tengah).'
        : 'Ujung adapter $j cm di bawah bibir, masih di dalam wajan (${fokus.toStringAsFixed(1)} cm dari dasar tengah).';
  }
}

HasilFokus hitungFokus(String diameter, String kedalaman) {
  final d = bacaAngka(diameter, 'Diameter wajan');
  final k = bacaAngka(kedalaman, 'Kedalaman wajan');
  if (d <= 0 || k <= 0) throw const GalatInput('Diameter dan kedalaman harus lebih dari 0 cm.');
  if (d > 500) throw const GalatInput('Diameter kebesaran. Wajan biasanya 30–100 cm, cek lagi satuannya (cm).');
  if (k >= d) throw const GalatInput('Kedalaman kok lebih besar dari diameter? Cek lagi ukurannya.');
  final f = d * d / (16 * k); // F = D² / (16·d)
  return HasilFokus(f, f - k);
}

/// Frekuensi tengah channel 2.4 GHz.
int frekuensiChannel(int channel) {
  if (channel < 1 || channel > 14) throw const GalatInput('Channel Wi-Fi 2.4 GHz cuma 1–14.');
  return channel == 14 ? 2484 : 2407 + 5 * channel; // ch1 = 2412 MHz
}

double fspl(double jarakKm, double fMhz) => 20 * log(jarakKm) / ln10 + 20 * log(fMhz) / ln10 + 32.44; // dB

enum Kategori {
  sangatBaik('Sangat baik'),
  baik('Baik'),
  lemah('Lemah'),
  putus('Putus / tidak stabil');

  final String label;
  const Kategori(this.label);
}

Kategori kategoriSinyal(double dbm) {
  if (dbm >= -65) return Kategori.sangatBaik; // streaming lancar
  if (dbm >= -75) return Kategori.baik; // browsing aman
  if (dbm >= -85) return Kategori.lemah; // sering lemot
  return Kategori.putus;
}

class HasilLink {
  final int frekuensi; // MHz
  final double fspl; // dB
  final double sinyal; // dBm
  Kategori get kategori => kategoriSinyal(sinyal);

  const HasilLink(this.frekuensi, this.fspl, this.sinyal);
}

HasilLink hitungLink({
  required String jarakKm,
  required int channel,
  required String dayaDbm,
  required String gainTx,
  required String gainRx,
}) {
  final jarak = bacaAngka(jarakKm, 'Jarak');
  if (jarak <= 0) throw const GalatInput('Jarak harus lebih dari 0 km. 100 meter = 0.1 km.');
  if (jarak > 100) throw const GalatInput('Jarak lebih dari 100 km tidak masuk akal buat antena wajan.');
  final daya = bacaAngka(dayaDbm, 'Daya pancar');
  if (daya < -10 || daya > 36) throw const GalatInput('Daya pancar biasanya -10 sampai 36 dBm (20 dBm = 100 mW).');
  final gt = bacaAngka(gainTx, 'Gain antena TX');
  final gr = bacaAngka(gainRx, 'Gain antena RX');
  if (gt < 0 || gt > 40 || gr < 0 || gr > 40) throw const GalatInput('Gain antena diisi 0–40 dBi.');
  final f = frekuensiChannel(channel);
  final rugi = fspl(jarak, f.toDouble());
  return HasilLink(f, rugi, daya + gt + gr - rugi); // Prx = Ptx + Gtx + Grx - FSPL
}
