import 'galat_input.dart';

// Util IPv4 bersama. Alamat disimpan sebagai int 32-bit (VM Dart 64-bit, aman).

const _penuh = 0xFFFFFFFF;
final _polaOktet = RegExp(r'^\d{1,3}$');

/// "192.168.1.1" -> int. null kalau formatnya salah.
int? parseIp(String teks) {
  final bagian = teks.trim().split('.');
  if (bagian.length != 4) return null;
  var hasil = 0;
  for (final b in bagian) {
    if (!_polaOktet.hasMatch(b)) return null;
    final n = int.parse(b);
    if (n > 255) return null;
    hasil = (hasil << 8) | n;
  }
  return hasil;
}

String keString(int ip) => '${(ip >> 24) & 255}.${(ip >> 16) & 255}.${(ip >> 8) & 255}.${ip & 255}';

/// Biner per oktet: 11000000.10101000.00000001.00000001
String keBiner(int ip) =>
    [24, 16, 8, 0].map((g) => ((ip >> g) & 255).toRadixString(2).padLeft(8, '0')).join('.');

int maskDariPrefix(int prefix) => prefix <= 0 ? 0 : (_penuh << (32 - prefix)) & _penuh;

/// null kalau mask tidak berurutan (mis. 255.0.255.0).
int? prefixDariMask(int mask) {
  for (var p = 0; p <= 32; p++) {
    if (maskDariPrefix(p) == mask) return p;
  }
  return null;
}

/// Terima "24", "/24", atau "255.255.255.0".
int? parsePrefix(String teks) {
  final t = teks.trim();
  if (t.contains('.')) {
    final m = parseIp(t);
    return m == null ? null : prefixDariMask(m);
  }
  final s = t.startsWith('/') ? t.substring(1) : t;
  if (!RegExp(r'^\d{1,2}$').hasMatch(s)) return null;
  final p = int.parse(s);
  return p <= 32 ? p : null;
}

int network(int ip, int prefix) => ip & maskDariPrefix(prefix);

int broadcast(int ip, int prefix) => network(ip, prefix) | (~maskDariPrefix(prefix) & _penuh);

/// Apakah [ip] ada di jaringan [net]/[prefix].
bool berisi(int net, int prefix, int ip) => network(ip, prefix) == network(net, prefix);

int jumlahAlamat(int prefix) => 1 << (32 - prefix);

int jumlahHost(int prefix) => prefix >= 31 ? 0 : jumlahAlamat(prefix) - 2;

/// IP sama dengan alamat network / broadcast (cuma berlaku untuk prefix <= 30).
bool alamatKhusus(int ip, int prefix) =>
    prefix <= 30 && (ip == network(ip, prefix) || ip == broadcast(ip, prefix));

/// RFC 1918.
bool ipPrivat(int ip) =>
    berisi(0x0A000000, 8, ip) || berisi(0xAC100000, 12, ip) || berisi(0xC0A80000, 16, ip);

class Cidr {
  final int ip;
  final int prefix;

  const Cidr(this.ip, this.prefix);

  /// "192.168.1.10/24" atau "192.168.1.10/255.255.255.0".
  static Cidr? parse(String teks) {
    final bagian = teks.trim().split('/');
    if (bagian.length != 2) return null;
    final ip = parseIp(bagian[0]);
    final p = bagian[1].trim().isEmpty ? null : parsePrefix(bagian[1]);
    if (ip == null || p == null) return null;
    return Cidr(ip, p);
  }

  int get mask => maskDariPrefix(prefix);
  int get net => network(ip, prefix);
  int get bc => broadcast(ip, prefix);
  bool get alamatNetwork => ip == net;
  bool berisiIp(int x) => berisi(ip, prefix, x);
  bool tumpang(Cidr lain) => berisiIp(lain.net) || lain.berisiIp(net);
  String get teksNetwork => '${keString(net)}/$prefix';

  @override
  String toString() => '${keString(ip)}/$prefix';
}

// Versi "wajib": langsung lempar galat ramah kalau salah.

int wajibIp(String teks, String nama) {
  if (teks.trim().isEmpty) throw GalatInput('$nama belum diisi.');
  final ip = parseIp(teks);
  if (ip == null) {
    throw GalatInput('$nama "${teks.trim()}" bukan IP yang valid. Tulis 4 angka 0–255 dipisah titik, contoh 192.168.1.10');
  }
  return ip;
}

int wajibPrefix(String teks, String nama) {
  if (teks.trim().isEmpty) throw GalatInput('$nama belum diisi.');
  final p = parsePrefix(teks);
  if (p == null) throw GalatInput('$nama "${teks.trim()}" salah. Tulis prefix 0–32 (mis. 24) atau mask (mis. 255.255.255.0)');
  return p;
}

Cidr wajibCidr(String teks, String nama) {
  if (teks.trim().isEmpty) throw GalatInput('$nama belum diisi.');
  final c = Cidr.parse(teks);
  if (c == null) throw GalatInput('$nama "${teks.trim()}" salah format. Contoh yang benar: 192.168.10.0/24');
  return c;
}
