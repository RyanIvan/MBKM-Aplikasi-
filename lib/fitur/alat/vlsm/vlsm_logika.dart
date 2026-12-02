import '../galat_input.dart';
import '../ipv4.dart';

class Kebutuhan {
  final String nama;
  final String host;

  const Kebutuhan(this.nama, this.host);
}

class BarisVlsm {
  final String nama;
  final int hostButuh;
  final int prefix;
  final int net;

  const BarisVlsm(this.nama, this.hostButuh, this.prefix, this.net);

  int get hostTersedia => jumlahHost(prefix);
  int get bc => broadcast(net, prefix);
  int get sisa => hostTersedia - hostButuh;
  String get teksNetwork => '${keString(net)}/$prefix';
  String get mask => keString(maskDariPrefix(prefix));
  String get teksBroadcast => keString(bc);
  String get rentang => '${keString(net + 1)} – ${keString(bc - 1)}';
}

class HasilVlsm {
  final Cidr induk;
  final List<BarisVlsm> baris;

  const HasilVlsm(this.induk, this.baris);

  int get terpakai => baris.fold(0, (n, b) => n + jumlahAlamat(b.prefix));
  int get sisaInduk => jumlahAlamat(induk.prefix) - terpakai;
}

// Cari prefix paling besar (subnet paling kecil) yang masih muat host + network + broadcast.
int prefixMinimal(int host) {
  for (var p = 30; p >= 0; p--) {
    if (host + 2 <= jumlahAlamat(p)) return p;
  }
  throw const GalatInput('Jumlah host terlalu besar.');
}

// Hitung VLSM: urutkan dari kebutuhan terbesar lalu alokasikan berurutan dari awal network induk.
HasilVlsm hitungVlsm(String induk, List<Kebutuhan> daftar) {
  final c = wajibCidr(induk, 'Network induk');
  if (!c.alamatNetwork) throw GalatInput('Network induk harus alamat network. Maksudnya ${c.teksNetwork}?');
  if (c.prefix > 30) throw const GalatInput('Network induk terlalu kecil, pakai prefix /30 atau lebih kecil.');
  if (daftar.isEmpty) throw const GalatInput('Tambahkan minimal satu kebutuhan ruang.');

  final nama = <String>{};
  final data = <(String, int)>[];
  for (var i = 0; i < daftar.length; i++) {
    final n = daftar[i].nama.trim();
    if (n.isEmpty) throw GalatInput('Nama ruang baris ${i + 1} belum diisi.');
    if (!nama.add(n.toLowerCase())) throw GalatInput('Nama ruang "$n" dipakai dua kali.');
    final h = bacaBulat(daftar[i].host, 'Jumlah host $n');
    if (h < 1) throw GalatInput('Jumlah host $n minimal 1.');
    if (h > 1 << 30) throw GalatInput('Jumlah host $n kebanyakan.');
    data.add((n, h));
  }
  data.sort((a, b) => b.$2.compareTo(a.$2));

  final hasil = <BarisVlsm>[];
  var awal = c.net;
  final ujung = c.bc;
  for (final (n, h) in data) {
    final p = prefixMinimal(h);
    final ukuran = jumlahAlamat(p);
    if (p < c.prefix || awal + ukuran - 1 > ujung) {
      final sisa = ujung - awal + 1;
      throw GalatInput(
        'Tidak muat: $n butuh /$p ($ukuran alamat), sisa alamat di ${c.teksNetwork} tinggal $sisa. '
        'Pakai network induk yang lebih besar.',
      );
    }
    hasil.add(BarisVlsm(n, h, p, awal));
    awal += ukuran;
  }
  return HasilVlsm(c, hasil);
}
