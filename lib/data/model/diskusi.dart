class PenulisDiskusi {
  final int id;
  final String nama;
  final String peran;
  final String? kelas;

  const PenulisDiskusi({required this.id, required this.nama, required this.peran, this.kelas});

  bool get guru => peran == 'guru' || peran == 'admin';

  factory PenulisDiskusi.dariJson(Map<String, dynamic> j) =>
      PenulisDiskusi(id: j['id'] as int, nama: j['nama'] as String, peran: j['peran'] as String, kelas: j['kelas'] as String?);
}

class Balasan {
  final int id;
  final String isi;
  final PenulisDiskusi penulis;
  final bool terpilih;
  final bool milikSaya;
  final String dibuatPada;

  const Balasan({required this.id, required this.isi, required this.penulis, this.terpilih = false, this.milikSaya = false, required this.dibuatPada});

  factory Balasan.dariJson(Map<String, dynamic> j) => Balasan(
        id: j['id'] as int,
        isi: j['isi'] as String,
        penulis: PenulisDiskusi.dariJson(Map<String, dynamic>.from(j['penulis'] as Map)),
        terpilih: (j['terpilih'] ?? false) as bool,
        milikSaya: (j['milik_saya'] ?? false) as bool,
        dibuatPada: j['dibuat_pada'] as String,
      );
}

/// GET /diskusi (daftar) dan GET /diskusi/{id} (beserta balasan).
class Topik {
  final int id;
  final String judul;
  final String isi;
  final PenulisDiskusi penulis;
  final String? ruangNama; // null = semua kelas
  final int? modulId;
  final int? modulNomor;
  final String? modulJudul;
  final int jumlahBalasan;
  final int jumlahIkut;
  final bool dijawabGuru;
  final bool disematkan;
  final bool selesai;
  final bool sayaIkut;
  final bool milikSaya;
  final String dibuatPada;
  final String aktivitasPada;
  final List<Balasan> balasan;

  const Topik({
    required this.id,
    required this.judul,
    required this.isi,
    required this.penulis,
    this.ruangNama,
    this.modulId,
    this.modulNomor,
    this.modulJudul,
    this.jumlahBalasan = 0,
    this.jumlahIkut = 0,
    this.dijawabGuru = false,
    this.disematkan = false,
    this.selesai = false,
    this.sayaIkut = false,
    this.milikSaya = false,
    required this.dibuatPada,
    required this.aktivitasPada,
    this.balasan = const [],
  });

  factory Topik.dariJson(Map<String, dynamic> j) {
    final m = j['modul'] is Map ? Map<String, dynamic>.from(j['modul'] as Map) : null;
    final r = j['ruang'] is Map ? Map<String, dynamic>.from(j['ruang'] as Map) : null;
    return Topik(
      id: j['id'] as int,
      judul: j['judul'] as String,
      isi: j['isi'] as String,
      penulis: PenulisDiskusi.dariJson(Map<String, dynamic>.from(j['penulis'] as Map)),
      ruangNama: r?['nama'] as String?,
      modulId: m?['id'] as int?,
      modulNomor: m?['nomor'] as int?,
      modulJudul: m?['judul'] as String?,
      jumlahBalasan: (j['jumlah_balasan'] ?? 0) as int,
      jumlahIkut: (j['jumlah_ikut'] ?? 0) as int,
      dijawabGuru: (j['dijawab_guru'] ?? false) as bool,
      disematkan: (j['disematkan'] ?? false) as bool,
      selesai: (j['selesai'] ?? false) as bool,
      sayaIkut: (j['saya_ikut'] ?? false) as bool,
      milikSaya: (j['milik_saya'] ?? false) as bool,
      dibuatPada: j['dibuat_pada'] as String,
      aktivitasPada: j['aktivitas_pada'] as String,
      balasan: ((j['balasan'] ?? const []) as List).map((e) => Balasan.dariJson(Map<String, dynamic>.from(e as Map))).toList(),
    );
  }
}

/// GET /notifikasi?sejak={id}
class Notifikasi {
  final int id;
  final String jenis; // balasan | modul | tugas | nilai
  final String judul;
  final String isi;
  final String? tautanJenis; // diskusi | modul
  final int? tautanId;
  final bool dibaca;
  final String dibuatPada;

  const Notifikasi({required this.id, required this.jenis, required this.judul, required this.isi, this.tautanJenis, this.tautanId, this.dibaca = false, required this.dibuatPada});

  factory Notifikasi.dariJson(Map<String, dynamic> j) {
    final t = j['tautan'] is Map ? Map<String, dynamic>.from(j['tautan'] as Map) : null;
    return Notifikasi(
      id: j['id'] as int,
      jenis: j['jenis'] as String,
      judul: j['judul'] as String,
      isi: j['isi'] as String,
      tautanJenis: t?['jenis'] as String?,
      tautanId: t?['id'] as int?,
      dibaca: (j['dibaca'] ?? false) as bool,
      dibuatPada: j['dibuat_pada'] as String,
    );
  }
}
