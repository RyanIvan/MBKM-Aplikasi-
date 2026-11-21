// logika cheat-sheet: model kartu + saring/cari. sengaja tanpa flutter biar gampang dites.

class KartuCheat {
  final String kunci;
  final int modul;
  final String topik;
  final String tahap;
  final String judul;
  final String label;
  final String kode;
  final String ket;

  const KartuCheat({
    required this.kunci,
    required this.modul,
    this.topik = '',
    this.tahap = '',
    required this.judul,
    this.label = '',
    required this.kode,
    this.ket = '',
  });

  factory KartuCheat.dariJson(Map<String, dynamic> j) => KartuCheat(
        kunci: j['kunci'] as String,
        modul: (j['modul'] as num).toInt(),
        topik: (j['topik'] ?? '') as String,
        tahap: (j['tahap'] ?? '') as String,
        judul: (j['judul'] ?? '') as String,
        label: (j['label'] ?? '') as String,
        kode: (j['kode'] ?? '') as String,
        ket: (j['ket'] ?? '') as String,
      );
}

/// isi berkas cheatsheet.json -> daftar kartu
List<KartuCheat> bacaKartu(Map<String, dynamic> json) =>
    ((json['kartu'] ?? const []) as List).map((e) => KartuCheat.dariJson(Map<String, dynamic>.from(e as Map))).toList();

/// saring kartu. q dicari di judul/kode/ket (tidak peka huruf besar),
/// modul null = semua, favorit diisi = hanya kartu yang kuncinya ada di set itu.
List<KartuCheat> saring(List<KartuCheat> semua, {String q = '', int? modul, Set<String>? favorit}) {
  final cari = q.trim().toLowerCase();
  return semua.where((k) {
    if (modul != null && k.modul != modul) return false;
    if (favorit != null && !favorit.contains(k.kunci)) return false;
    if (cari.isEmpty) return true;
    return k.judul.toLowerCase().contains(cari) || k.kode.toLowerCase().contains(cari) || k.ket.toLowerCase().contains(cari);
  }).toList();
}

/// daftar nomor modul yang ada, urut naik (dipakai buat chip filter)
List<int> daftarModul(List<KartuCheat> semua) => (semua.map((k) => k.modul).toSet().toList()..sort());

/// kelompokkan per modul + topik, urutan kartu di dalam kelompok tetap
List<({int modul, String topik, List<KartuCheat> kartu})> kelompokkan(List<KartuCheat> kartu) {
  final hasil = <({int modul, String topik, List<KartuCheat> kartu})>[];
  // sort bawaan dart tidak stabil, jadi kumpulkan per modul dulu
  final perModul = <int, List<KartuCheat>>{};
  for (final k in kartu) {
    perModul.putIfAbsent(k.modul, () => []).add(k);
  }
  final urut = [for (final m in perModul.keys.toList()..sort()) ...perModul[m]!];
  for (final k in urut) {
    if (hasil.isNotEmpty && hasil.last.modul == k.modul && hasil.last.topik == k.topik) {
      hasil.last.kartu.add(k);
    } else {
      hasil.add((modul: k.modul, topik: k.topik, kartu: [k]));
    }
  }
  return hasil;
}
