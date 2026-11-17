import '../galat_input.dart';
import '../ipv4.dart';

class Poin {
  final bool ok;
  final String teks;

  const Poin(this.ok, this.teks);
}

class HasilCek {
  final bool satuJaringan;
  final String netA;
  final String netB;
  final List<Poin> poin;
  final List<String> saran;

  const HasilCek({required this.satuJaringan, required this.netA, required this.netB, required this.poin, required this.saran});

  bool get aman => poin.every((p) => p.ok);
}

// --- pola IP buat saran, mis. 192.168.1.x/24 ---
String polaIp(int net, int prefix) {
  final o = keString(net).split('.');
  return switch (prefix) {
    24 => '${o[0]}.${o[1]}.${o[2]}.x/24 (x = 1–254)',
    16 => '${o[0]}.${o[1]}.x.y/16',
    8 => '${o[0]}.x.y.z/8',
    _ => 'IP antara ${keString(net + 1)} – ${keString(broadcast(net, prefix) - 1)} dengan prefix /$prefix',
  };
}

// --- cari IP host kosong di jaringan, selain yang sudah dipakai ---
int? ipKosong(int net, int prefix, Set<int> dipakai) {
  final akhir = broadcast(net, prefix);
  for (var ip = net + 1; ip < akhir && ip < net + 1000; ip++) {
    if (!dipakai.contains(ip)) return ip;
  }
  return null;
}

int _prefixPc(String teks, String nama) {
  final p = wajibPrefix(teks, nama);
  if (p < 1 || p > 30) throw GalatInput('$nama /$p tidak bisa dipakai PC. Pakai /1 sampai /30 (biasanya /24).');
  return p;
}

HasilCek cekJaringan({
  required String ipA,
  required String prefixA,
  required String ipB,
  required String prefixB,
  String gateway = '',
}) {
  // --- baca input ---
  final a = wajibIp(ipA, 'IP PC A');
  final pa = _prefixPc(prefixA, 'Prefix PC A');
  final b = wajibIp(ipB, 'IP PC B');
  final pb = _prefixPc(prefixB, 'Prefix PC B');
  final gw = gateway.trim().isEmpty ? null : wajibIp(gateway, 'Gateway');

  final netA = network(a, pa);
  final netB = network(b, pb);
  final poin = <Poin>[];
  final saran = <String>[];

  // --- alamat network/broadcast tidak boleh dipakai PC ---
  for (final (nama, ip, p) in [('PC A', a, pa), ('PC B', b, pb)]) {
    if (ip == network(ip, p)) {
      poin.add(Poin(false, 'IP $nama (${keString(ip)}) adalah alamat network, tidak boleh dipakai host.'));
      saran.add('Ganti IP $nama, misal ${keString(ip + 1)}/$p.');
    } else if (ip == broadcast(ip, p)) {
      poin.add(Poin(false, 'IP $nama (${keString(ip)}) adalah alamat broadcast, tidak boleh dipakai host.'));
      saran.add('Ganti IP $nama, misal ${keString(ip - 1)}/$p.');
    }
  }

  // --- satu jaringan atau tidak ---
  final satu = pa == pb && netA == netB;
  if (pa != pb) {
    poin.add(Poin(false, 'Prefix beda: PC A /$pa, PC B /$pb. Dua PC satu jaringan harus pakai prefix yang sama.'));
    saran.add('Samakan prefix PC B jadi /$pa.');
  }
  if (satu) {
    poin.add(Poin(true, 'PC A dan PC B satu jaringan (${keString(netA)}/$pa).'));
  } else {
    poin.add(Poin(false, 'Beda jaringan: PC A di ${keString(netA)}/$pa, PC B di ${keString(netB)}/$pb.'));
    if (netA != network(b, pa)) saran.add('PC B beda jaringan, ubah ke ${polaIp(netA, pa)}, jangan sama dengan PC A.');
  }

  // --- IP bentrok ---
  if (a == b) {
    poin.add(const Poin(false, 'IP PC A dan PC B sama persis (bentrok). Salah satu tidak akan bisa terhubung.'));
    final ganti = ipKosong(netA, pa, {a, ?gw});
    if (ganti != null) saran.add('Ganti IP PC B, misal ${keString(ganti)}/$pa.');
  } else {
    poin.add(const Poin(true, 'IP PC A dan PC B tidak bentrok.'));
  }

  // --- gateway ---
  if (gw != null) {
    final g = keString(gw);
    if (gw == a || gw == b) {
      poin.add(Poin(false, 'Gateway $g sama dengan IP ${gw == a ? 'PC A' : 'PC B'} (bentrok).'));
      saran.add('Gateway biasanya IP router, misal ${keString(netA + 1)}. PC pakai IP lain.');
    }
    if (alamatKhusus(gw, pa)) {
      poin.add(Poin(false, 'Gateway $g adalah alamat network/broadcast, tidak bisa dipakai.'));
      saran.add('Pakai gateway seperti ${keString(netA + 1)}.');
    }
    for (final (nama, net, p) in [('PC A', netA, pa), ('PC B', netB, pb)]) {
      if (berisi(net, p, gw)) {
        poin.add(Poin(true, 'Gateway $g ada di jaringan $nama.'));
      } else {
        poin.add(Poin(false, 'Gateway $g di luar jaringan $nama (${keString(net)}/$p), $nama tidak bisa keluar jaringan.'));
      }
    }
    if (!berisi(netA, pa, gw)) saran.add('Ubah gateway ke IP router di jaringan PC A, misal ${keString(netA + 1)}.');
  }

  return HasilCek(
    satuJaringan: satu,
    netA: '${keString(netA)}/$pa',
    netB: '${keString(netB)}/$pb',
    poin: poin,
    saran: saran,
  );
}
