import '../galat_input.dart';
import '../ipv4.dart';

// basis desimal: 1 Mbps = 1000 kbps, 1 byte = 8 bit
enum SatuanBw {
  kbps('kbps'),
  mbps('Mbps'),
  mbs('MB/s');

  final String label;
  const SatuanBw(this.label);
}

class HasilKonversiBw {
  final double kbps;

  const HasilKonversiBw(this.kbps);

  double get mbps => kbps / 1000;
  double get mbs => kbps / 8000;
}

HasilKonversiBw konversiBw(String nilai, SatuanBw dari) {
  final n = bacaAngka(nilai, 'Nilai bandwidth');
  if (n <= 0) throw const GalatInput('Nilai bandwidth harus lebih dari 0.');
  return HasilKonversiBw(switch (dari) {
    SatuanBw.kbps => n,
    SatuanBw.mbps => n * 1000,
    SatuanBw.mbs => n * 8000,
  });
}

// format rate RouterOS: 5M / 2500k
String formatRate(double mbps) {
  final k = (mbps * 1000).round();
  return k % 1000 == 0 ? '${k ~/ 1000}M' : '${k}k';
}

class HasilPcq {
  final double jatahMbps;
  final String pcqRate;
  final String skrip;

  const HasilPcq(this.jatahMbps, this.pcqRate, this.skrip);
}

HasilPcq bagiPcq(String totalMbps, String jumlahKlien, {String target = '192.168.10.0/24'}) {
  final total = bacaAngka(totalMbps, 'Total bandwidth');
  if (total <= 0) throw const GalatInput('Total bandwidth harus lebih dari 0 Mbps.');
  if (total > 100000) throw const GalatInput('Total bandwidth kebesaran, maksimal 100000 Mbps.');
  final klien = bacaBulat(jumlahKlien, 'Jumlah klien');
  if (klien < 1) throw const GalatInput('Jumlah klien aktif minimal 1.');
  if (klien > 10000) throw const GalatInput('Jumlah klien kebanyakan, maksimal 10000.');
  final lan = wajibCidr(target, 'Jaringan LAN');
  if (!lan.alamatNetwork) {
    throw GalatInput('Jaringan LAN harus alamat network, mis. ${lan.teksNetwork}.');
  }
  final jatah = total / klien;
  if (jatah < 0.001) throw const GalatInput('Jatah per klien di bawah 1 kbps, kurangi jumlah klien.');
  final rate = formatRate(jatah);
  final max = formatRate(total);
  final skrip = [
    '/queue type add name=pcq-down kind=pcq pcq-classifier=dst-address pcq-rate=$rate',
    '/queue type add name=pcq-up kind=pcq pcq-classifier=src-address pcq-rate=$rate',
    '/queue simple add name=bagi-rata target=$lan queue=pcq-up/pcq-down max-limit=$max/$max',
  ].join('\n');
  return HasilPcq(jatah, rate, skrip);
}

enum SatuanBerkas {
  mb('MB'),
  gb('GB');

  final String label;
  const SatuanBerkas(this.label);
}

class HasilUnduh {
  final int detik;
  final double kecepatanEfektif; // Mbps

  const HasilUnduh(this.detik, this.kecepatanEfektif);

  String get teks => formatDurasi(detik);
}

// 1 GB = 1024 MB (sama kayak yang tampil di file manager)
HasilUnduh estimasiUnduh(String ukuran, SatuanBerkas satuan, String kecepatanMbps, {double efisiensi = 0.9}) {
  final u = bacaAngka(ukuran, 'Ukuran berkas');
  if (u <= 0) throw const GalatInput('Ukuran berkas harus lebih dari 0.');
  final v = bacaAngka(kecepatanMbps, 'Kecepatan');
  if (v <= 0) throw const GalatInput('Kecepatan internet harus lebih dari 0 Mbps.');
  final mb = satuan == SatuanBerkas.gb ? u * 1024 : u;
  final efektif = v * efisiensi;
  final detik = (mb * 8 / efektif).ceil();
  return HasilUnduh(detik, efektif);
}

// detik -> jj:mm:dd
String formatDurasi(int detik) {
  if (detik < 0) throw const GalatInput('Durasi tidak boleh negatif.');
  String d2(int n) => n.toString().padLeft(2, '0');
  return '${d2(detik ~/ 3600)}:${d2(detik % 3600 ~/ 60)}:${d2(detik % 60)}';
}
