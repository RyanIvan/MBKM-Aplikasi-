import '../galat_input.dart';
import '../ipv4.dart';

enum Tingkat { galat, peringatan }

class Temuan {
  final Tingkat tingkat;
  final String pesan;

  const Temuan(this.tingkat, this.pesan);
}

class EntriIp {
  final int baris;
  final String perangkat;
  final String iface;
  final Cidr alamat;

  const EntriIp(this.baris, this.perangkat, this.iface, this.alamat);

  String get label => 'baris $baris ($perangkat $iface)';
}

class HasilAudit {
  final List<EntriIp> entri;
  final List<Temuan> temuan;

  const HasilAudit(this.entri, this.temuan);

  bool get lulus => temuan.isEmpty;
  int get jumlahGalat => temuan.where((t) => t.tingkat == Tingkat.galat).length;
  int get jumlahPeringatan => temuan.where((t) => t.tingkat == Tingkat.peringatan).length;
}

const contohAudit = '''perangkat, interface, ip/prefix
R1, ether1, 10.10.10.1/30
R2, ether1, 10.10.10.2/30
R1, ether2, 192.168.10.1/24
PC1, eth0, 192.168.10.10/24
PC2, eth0, 192.168.10.10/24
R2, ether2, 192.168.10.129/25
PC3, eth0, 192.168.20.255/24''';

HasilAudit auditIp(String teks) {
  if (teks.trim().isEmpty) throw const GalatInput('Tempel atau isi tabel pengalamatan dulu.');

  final entri = <EntriIp>[];
  final temuan = <Temuan>[];
  final baris = teks.split(RegExp(r'\r?\n'));
  var pertama = true;

  for (var i = 0; i < baris.length; i++) {
    final isi = baris[i].trim();
    final no = i + 1;
    if (isi.isEmpty) continue;
    // pemisah boleh koma, titik koma, atau tab
    final kolom = isi.split(RegExp(r'[,;\t]')).map((k) => k.trim()).toList();
    // baris judul dilewati
    final judul = pertama && kolom.first.toLowerCase().startsWith('perangkat');
    pertama = false;
    if (judul) continue;

    if (kolom.length != 3 || kolom.any((k) => k.isEmpty)) {
      temuan.add(Temuan(Tingkat.galat, 'Baris $no: format salah, harus "perangkat, interface, ip/prefix".'));
      continue;
    }
    final c = Cidr.parse(kolom[2]);
    if (c == null) {
      temuan.add(Temuan(Tingkat.galat, 'Baris $no: "${kolom[2]}" bukan ip/prefix yang valid (contoh 192.168.1.1/24).'));
      continue;
    }
    final e = EntriIp(no, kolom[0], kolom[1], c);
    entri.add(e);

    // ip tidak boleh sama dengan alamat network/broadcast
    if (c.prefix <= 30 && c.ip == c.net) {
      temuan.add(Temuan(Tingkat.galat, '${_besar(e.label)}: ${keString(c.ip)} adalah alamat network dari ${c.teksNetwork}.'));
    } else if (c.prefix <= 30 && c.ip == c.bc) {
      temuan.add(Temuan(Tingkat.galat, '${_besar(e.label)}: ${keString(c.ip)} adalah alamat broadcast dari ${c.teksNetwork}.'));
    }
  }

  if (entri.isEmpty && temuan.isEmpty) throw const GalatInput('Belum ada baris data, baru judul saja.');

  // cari ip yang dipakai lebih dari satu kali
  final perIp = <int, List<EntriIp>>{};
  for (final e in entri) {
    perIp.putIfAbsent(e.alamat.ip, () => []).add(e);
  }
  for (final daftar in perIp.values.where((d) => d.length > 1)) {
    temuan.add(Temuan(Tingkat.galat, 'IP ${keString(daftar.first.alamat.ip)} dipakai dobel: ${daftar.map((e) => e.label).join(', ')}.'));
  }

  // subnet yang tumpang tindih tapi prefixnya beda
  final subnet = <String, EntriIp>{};
  for (final e in entri) {
    subnet.putIfAbsent(e.alamat.teksNetwork, () => e);
  }
  final unik = subnet.values.toList();
  for (var a = 0; a < unik.length; a++) {
    for (var b = a + 1; b < unik.length; b++) {
      final x = unik[a].alamat;
      final y = unik[b].alamat;
      if (x.prefix != y.prefix && x.tumpang(y)) {
        temuan.add(
          Temuan(
            Tingkat.peringatan,
            'Subnet ${x.teksNetwork} (${unik[a].label}) tumpang tindih dengan ${y.teksNetwork} (${unik[b].label}). '
            'Cek lagi prefixnya, satu segmen harus pakai prefix yang sama.',
          ),
        );
      }
    }
  }

  // urutkan: galat dulu baru peringatan
  temuan.sort((p, q) => p.tingkat.index.compareTo(q.tingkat.index));
  return HasilAudit(entri, temuan);
}

String _besar(String s) => s[0].toUpperCase() + s.substring(1);
