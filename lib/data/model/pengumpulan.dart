class Berkas {
  final int id;
  final String butir;
  final String nama;
  final String mime;
  final int ukuran;
  final String url;
  final String? dibuatPada;

  const Berkas({required this.id, required this.butir, required this.nama, required this.mime, this.ukuran = 0, required this.url, this.dibuatPada});

  bool get gambar => mime.startsWith('image/');

  factory Berkas.dariJson(Map<String, dynamic> j) => Berkas(
        id: j['id'] as int,
        butir: (j['butir'] ?? '') as String,
        nama: (j['nama'] ?? '') as String,
        mime: (j['mime'] ?? '') as String,
        ukuran: (j['ukuran'] ?? 0) as int,
        url: j['url'] as String,
        dibuatPada: j['dibuat_pada'] as String?,
      );
}

/// Satu isian di form pengumpulan. jenis: teks | paragraf | pilihan | angka | berkas
class Butir {
  final String id;
  final String jenis;
  final String label;
  final String? petunjuk;
  final bool wajib;
  final List<String> opsi;
  final int maksBerkas;
  final String? jawaban;
  final List<Berkas> berkas;

  const Butir({
    required this.id,
    required this.jenis,
    required this.label,
    this.petunjuk,
    this.wajib = false,
    this.opsi = const [],
    this.maksBerkas = 3,
    this.jawaban,
    this.berkas = const [],
  });

  factory Butir.dariJson(Map<String, dynamic> j) => Butir(
        id: j['id'] as String,
        jenis: j['jenis'] as String,
        label: (j['label'] ?? '') as String,
        petunjuk: j['petunjuk'] as String?,
        wajib: (j['wajib'] ?? false) as bool,
        opsi: ((j['opsi'] ?? const []) as List).map((e) => e.toString()).toList(),
        maksBerkas: (j['maks_berkas'] ?? 3) as int,
        jawaban: j['jawaban'] as String?,
        berkas: ((j['berkas'] ?? const []) as List).map((e) => Berkas.dariJson(Map<String, dynamic>.from(e as Map))).toList(),
      );
}

class BagianPengumpulan {
  final String judul;
  final List<Butir> butir;

  const BagianPengumpulan({required this.judul, required this.butir});

  factory BagianPengumpulan.dariJson(Map<String, dynamic> j) => BagianPengumpulan(
        judul: (j['judul'] ?? '') as String,
        butir: ((j['butir'] ?? const []) as List).map((e) => Butir.dariJson(Map<String, dynamic>.from(e as Map))).toList(),
      );
}

/// GET /modul/{id}/pengumpulan
class Pengumpulan {
  final String judul;
  final String? petunjuk;
  final String status; // belum | draf | dikumpulkan
  final String? dikumpulkanPada;
  final int? nilai;
  final String? catatanGuru;
  final List<String> jenisBerkas;
  final int maksByte;
  final List<BagianPengumpulan> bagian;

  const Pengumpulan({
    required this.judul,
    this.petunjuk,
    required this.status,
    this.dikumpulkanPada,
    this.nilai,
    this.catatanGuru,
    this.jenisBerkas = const [],
    this.maksByte = 20971520,
    this.bagian = const [],
  });

  bool get terkirim => status == 'dikumpulkan';
  List<Butir> get semuaButir => [for (final b in bagian) ...b.butir];

  factory Pengumpulan.dariJson(Map<String, dynamic> j) => Pengumpulan(
        judul: (j['judul'] ?? '') as String,
        petunjuk: j['petunjuk'] as String?,
        status: j['status'] as String,
        dikumpulkanPada: j['dikumpulkan_pada'] as String?,
        nilai: j['nilai'] as int?,
        catatanGuru: j['catatan_guru'] as String?,
        jenisBerkas: ((j['jenis_berkas'] ?? const []) as List).map((e) => e.toString()).toList(),
        maksByte: (j['maks_byte'] ?? 20971520) as int,
        bagian: ((j['bagian'] ?? const []) as List).map((e) => BagianPengumpulan.dariJson(Map<String, dynamic>.from(e as Map))).toList(),
      );
}
