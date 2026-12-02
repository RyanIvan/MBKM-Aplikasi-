import '../galat_input.dart';
import '../ipv4.dart';

/// Satu baris tabel routing, mirip `/ip route` di MikroTik.
class Rute {
  final Cidr dst;
  final int gateway;
  final int distance;

  const Rute(this.dst, this.gateway, this.distance);

  String get teksDst => dst.teksNetwork;
  String get teksGateway => keString(gateway);

  @override
  String toString() => '$teksDst via $teksGateway (distance $distance)';
}

/// Hasil pencarian rute untuk satu IP tujuan.
class HasilCari {
  final Rute? terpilih;
  final List<String> langkah;

  const HasilCari(this.terpilih, this.langkah);
}

/// Tabel routing sederhana: tambah, hapus, lalu cari rute terbaik.
class TabelRouting {
  final List<Rute> rute = [];

  /// Validasi input lalu tambahkan rute. Lempar [GalatInput] kalau salah.
  Rute tambah(String dst, String gateway, String distance) {
    final c = wajibCidr(dst, 'Dst-address');
    if (!c.alamatNetwork) {
      throw GalatInput('Dst-address harus alamat network. Maksudnya ${c.teksNetwork}?');
    }
    final gw = wajibIp(gateway, 'Gateway');
    final d = bacaBulat(distance, 'Distance');
    if (d < 1 || d > 255) throw const GalatInput('Distance harus 1–255 (makin kecil makin diutamakan).');
    if (rute.any((r) => r.dst.net == c.net && r.dst.prefix == c.prefix && r.gateway == gw && r.distance == d)) {
      throw const GalatInput('Rute yang sama persis sudah ada di tabel.');
    }
    final baru = Rute(c, gw, d);
    rute.add(baru);
    return baru;
  }

  void hapus(int indeks) => rute.removeAt(indeks);

  void kosongkan() => rute.clear();

  /// Isi contoh skenario Modul 7: dua LAN cabang, satu rute cadangan, dan default route ke ISP.
  void isiContoh() {
    kosongkan();
    tambah('0.0.0.0/0', '10.10.10.1', '1');
    tambah('192.168.0.0/16', '10.20.20.2', '1');
    tambah('192.168.20.0/24', '10.30.30.2', '1');
    tambah('192.168.20.0/24', '10.40.40.2', '2');
  }

  /// Longest prefix match. Kalau prefix seri, ambil distance terkecil.
  HasilCari cari(String ipTujuan) {
    final ip = wajibIp(ipTujuan, 'IP tujuan');
    final langkah = <String>[];
    if (rute.isEmpty) {
      return const HasilCari(null, ['Tabel routing masih kosong, tambah rute dulu.']);
    }

    final cocok = <Rute>[];
    for (final r in rute) {
      final netTujuan = keString(network(ip, r.dst.prefix));
      if (r.dst.berisiIp(ip)) {
        cocok.add(r);
        langkah.add(
          r.dst.prefix == 0
              ? '✔ ${r.teksDst} cocok: default route menampung semua tujuan.'
              : '✔ ${r.teksDst} cocok: ${keString(ip)} di-AND mask /${r.dst.prefix} = $netTujuan.',
        );
      } else {
        langkah.add('✘ ${r.teksDst} tidak cocok: ${keString(ip)} di-AND mask /${r.dst.prefix} = $netTujuan, bukan ${keString(r.dst.net)}.');
      }
    }

    if (cocok.isEmpty) {
      langkah.add('Tidak ada rute yang cocok, paket dibuang (unreachable). Tambahkan default route 0.0.0.0/0.');
      return HasilCari(null, langkah);
    }

    final terpanjang = cocok.map((r) => r.dst.prefix).reduce((a, b) => a > b ? a : b);
    final kandidat = cocok.where((r) => r.dst.prefix == terpanjang).toList();
    langkah.add('Prefix terpanjang yang cocok: /$terpanjang (${kandidat.length} rute).');

    var pilih = kandidat.first;
    if (kandidat.length > 1) {
      for (final r in kandidat) {
        if (r.distance < pilih.distance) pilih = r;
      }
      langkah.add('Prefix seri, dipilih distance terkecil: ${pilih.distance}. Rute lain jadi cadangan.');
      if (kandidat.where((r) => r.distance == pilih.distance).length > 1) {
        langkah.add('Ada lebih dari satu rute dengan distance sama, dipakai yang paling atas (di router asli bisa ECMP).');
      }
    }
    langkah.add('Paket ke ${keString(ip)} dikirim lewat gateway ${pilih.teksGateway}.');
    return HasilCari(pilih, langkah);
  }
}
