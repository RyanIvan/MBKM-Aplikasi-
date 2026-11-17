import '../galat_input.dart';
import '../ipv4.dart';

// hasil konversi 1 alamat
class HasilKonversi {
  final int ip;
  final String kelas;
  final String jenis;
  final String? maskDefault;
  final int? prefixDefault;

  const HasilKonversi({required this.ip, required this.kelas, required this.jenis, this.maskDefault, this.prefixDefault});

  String get desimal => keString(ip);
  String get biner => keBiner(ip);
}

// kelas dari oktet pertama
String kelasIp(int ip) {
  final o = (ip >> 24) & 255;
  if (o < 128) return 'A';
  if (o < 192) return 'B';
  if (o < 224) return 'C';
  if (o < 240) return 'D';
  return 'E';
}

// jenis alamat
String jenisIp(int ip) {
  if (berisi(0x7F000000, 8, ip)) return 'Loopback';
  if (ipPrivat(ip)) return 'Privat';
  if (berisi(0xA9FE0000, 16, ip)) return 'APIPA';
  if (berisi(0xE0000000, 4, ip)) return 'Multicast';
  if (ip == 0xFFFFFFFF) return 'Broadcast terbatas';
  if (berisi(0, 8, ip)) return 'Khusus (0.x.x.x, tidak dipakai host)';
  if (berisi(0xF0000000, 4, ip)) return 'Cadangan (eksperimen)';
  return 'Publik';
}

// rangkum semua info
HasilKonversi analisis(int ip) {
  final kelas = kelasIp(ip);
  final prefix = switch (kelas) { 'A' => 8, 'B' => 16, 'C' => 24, _ => null };
  return HasilKonversi(
    ip: ip,
    kelas: kelas,
    jenis: jenisIp(ip),
    prefixDefault: prefix,
    maskDefault: prefix == null ? null : keString(maskDariPrefix(prefix)),
  );
}

// desimal -> biner
HasilKonversi dariDesimal(String teks) {
  if (teks.trim().isEmpty) throw const GalatInput('Isi alamat IP dulu ya.');
  final ip = parseIp(teks);
  if (ip == null) {
    throw const GalatInput('Format IP salah. Tulis 4 angka 0–255 dipisah titik, contoh 192.168.1.10');
  }
  return analisis(ip);
}

// biner -> desimal, boleh pakai titik atau 32 digit nyambung
HasilKonversi dariBiner(String teks) {
  final t = teks.replaceAll(RegExp(r'\s'), '');
  if (t.isEmpty) throw const GalatInput('Isi alamat biner dulu ya.');
  if (!RegExp(r'^[01.]+$').hasMatch(t)) {
    throw const GalatInput('Biner cuma boleh berisi angka 0 dan 1 (plus titik pemisah).');
  }
  var oktet = t.split('.');
  if (oktet.length == 1 && t.length == 32) {
    oktet = [for (var i = 0; i < 32; i += 8) t.substring(i, i + 8)];
  }
  if (oktet.length != 4) {
    throw const GalatInput('Biner harus 4 oktet dipisah titik, contoh 11000000.10101000.00000001.00001010');
  }
  var ip = 0;
  for (var i = 0; i < 4; i++) {
    if (oktet[i].length != 8) {
      throw GalatInput('Oktet ke-${i + 1} harus pas 8 digit (sekarang ${oktet[i].length} digit).');
    }
    ip = (ip << 8) | int.parse(oktet[i], radix: 2);
  }
  return analisis(ip);
}
