/// Satu dari enam langkah modul: materi, simulasi, praktikum, lkpd (pengumpulan), lembar (LKPD), refleksi.
class Langkah {
  final String kunci;
  final String judul;
  final String keterangan;
  final String status; // selesai | berjalan | belum | segera | terkunci

  const Langkah({required this.kunci, required this.judul, required this.keterangan, required this.status});

  factory Langkah.dariJson(Map<String, dynamic> j) =>
      Langkah(kunci: j['kunci'] as String, judul: j['judul'] as String, keterangan: (j['keterangan'] ?? '') as String, status: j['status'] as String);

  /// Langkah yang tampilannya dibuat khusus di aplikasi (materi, praktikum, pengumpulan).
  bool get adaDiAplikasi => kunci == 'materi' || kunci == 'praktikum' || kunci == 'lkpd';

  /// Langkah lain (simulasi, LKPD, refleksi) dibuka sebagai halaman web di dalam aplikasi.
  bool get lewatWeb => !adaDiAplikasi;
}

/// GET /modul (ringkas) dan GET /modul/{id} (detail: tujuan, langkah, materi_url, bacaan_url).
class Modul {
  final int id;
  final int nomor;
  final String judul;
  final String? ringkasan;
  final String? tanggal;
  final String status; // terbit | segera | terkunci
  final String? ikon;
  final int? persen;
  final List<String> tujuan;
  final List<Langkah> langkah;
  final String? materiUrl;
  final String? bacaanUrl;

  const Modul({
    required this.id,
    required this.nomor,
    required this.judul,
    this.ringkasan,
    this.tanggal,
    required this.status,
    this.ikon,
    this.persen,
    this.tujuan = const [],
    this.langkah = const [],
    this.materiUrl,
    this.bacaanUrl,
  });

  bool get terbit => status == 'terbit';

  factory Modul.dariJson(Map<String, dynamic> j) => Modul(
    id: j['id'] as int,
    nomor: j['nomor'] as int,
    judul: j['judul'] as String,
    ringkasan: j['ringkasan'] as String?,
    tanggal: j['tanggal'] as String?,
    status: j['status'] as String,
    ikon: j['ikon'] as String?,
    persen: j['persen'] as int?,
    tujuan: ((j['tujuan'] ?? const []) as List).map((e) => e.toString()).toList(),
    langkah: ((j['langkah'] ?? const []) as List).map((e) => Langkah.dariJson(Map<String, dynamic>.from(e as Map))).toList(),
    materiUrl: j['materi_url'] as String?,
    bacaanUrl: j['bacaan_url'] as String?,
  );
}
