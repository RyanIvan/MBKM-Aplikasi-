class LangkahPraktikum {
  final int no;
  final String judul;
  final String isi;
  final List<String> gambar;
  final String? kode;
  final String? kodeLabel;
  final List<String> tabelKolom;
  final List<List<String>> tabelBaris;
  final String? catatan;
  final List<String> cek;

  const LangkahPraktikum({
    required this.no,
    required this.judul,
    required this.isi,
    this.gambar = const [],
    this.kode,
    this.kodeLabel,
    this.tabelKolom = const [],
    this.tabelBaris = const [],
    this.catatan,
    this.cek = const [],
  });

  factory LangkahPraktikum.dariJson(Map<String, dynamic> j) {
    final t = j['tabel'] is Map ? Map<String, dynamic>.from(j['tabel'] as Map) : const <String, dynamic>{};
    return LangkahPraktikum(
      no: j['no'] as int,
      judul: (j['judul'] ?? '') as String,
      isi: (j['isi'] ?? '') as String,
      gambar: ((j['gambar'] ?? const []) as List).map((e) => e.toString()).toList(),
      kode: j['kode'] as String?,
      kodeLabel: j['kode_label'] as String?,
      tabelKolom: ((t['kolom'] ?? const []) as List).map((e) => e.toString()).toList(),
      tabelBaris: ((t['baris'] ?? const []) as List).map((b) => (b as List).map((e) => e.toString()).toList()).toList(),
      catatan: j['catatan'] as String?,
      cek: ((j['cek'] ?? const []) as List).map((e) => e.toString()).toList(),
    );
  }
}

class TahapPraktikum {
  final String judul;
  final List<LangkahPraktikum> langkah;

  const TahapPraktikum({required this.judul, required this.langkah});

  factory TahapPraktikum.dariJson(Map<String, dynamic> j) => TahapPraktikum(
        judul: (j['judul'] ?? '') as String,
        langkah: ((j['langkah'] ?? const []) as List).map((e) => LangkahPraktikum.dariJson(Map<String, dynamic>.from(e as Map))).toList(),
      );
}

class KemajuanPraktikum {
  final int langkah;
  final int total;
  final bool selesai;

  const KemajuanPraktikum({required this.langkah, required this.total, required this.selesai});

  factory KemajuanPraktikum.dariJson(Map<String, dynamic> j) =>
      KemajuanPraktikum(langkah: j['langkah'] as int, total: j['total'] as int, selesai: j['selesai'] as bool);
}

/// GET /modul/{id}/praktikum
class Praktikum {
  final String judul;
  final String? sub;
  final String? durasi;
  final List<String> tujuan;
  final List<String> alat;
  final String? topologiGambar;
  final List<TahapPraktikum> tahap;
  final List<String> tantangan;
  final List<List<String>> masalah; // [gejala, penyebab, solusi]
  final KemajuanPraktikum kemajuan;

  const Praktikum({
    required this.judul,
    this.sub,
    this.durasi,
    this.tujuan = const [],
    this.alat = const [],
    this.topologiGambar,
    this.tahap = const [],
    this.tantangan = const [],
    this.masalah = const [],
    required this.kemajuan,
  });

  List<LangkahPraktikum> get semuaLangkah => [for (final t in tahap) ...t.langkah];

  factory Praktikum.dariJson(Map<String, dynamic> j) {
    List<String> daftar(Object? v) => ((v ?? const []) as List).map((e) => e.toString()).toList();
    final topo = j['topologi'] is Map ? Map<String, dynamic>.from(j['topologi'] as Map) : null;
    return Praktikum(
      judul: (j['judul'] ?? '') as String,
      sub: j['sub'] as String?,
      durasi: j['durasi']?.toString(),
      tujuan: daftar(j['tujuan']),
      alat: daftar(j['alat']),
      topologiGambar: topo?['gambar'] as String?,
      tahap: ((j['tahap'] ?? const []) as List).map((e) => TahapPraktikum.dariJson(Map<String, dynamic>.from(e as Map))).toList(),
      tantangan: daftar(j['tantangan']),
      masalah: ((j['masalah'] ?? const []) as List).map((b) => (b as List).map((e) => e.toString()).toList()).toList(),
      kemajuan: KemajuanPraktikum.dariJson(Map<String, dynamic>.from(j['kemajuan'] as Map)),
    );
  }
}
