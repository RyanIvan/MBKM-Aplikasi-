import 'pengumpulan.dart';

/// GET /kelas (guru/admin)
class KelasGuru {
  final int id;
  final String nama;
  final String? kode;
  final bool aktif;
  final String? guru;
  final int jumlahSiswa;

  const KelasGuru({required this.id, required this.nama, this.kode, this.aktif = true, this.guru, this.jumlahSiswa = 0});

  factory KelasGuru.dariJson(Map<String, dynamic> j) => KelasGuru(
        id: j['id'] as int,
        nama: j['nama'] as String,
        kode: j['kode'] as String?,
        aktif: (j['aktif'] ?? true) as bool,
        guru: j['guru'] as String?,
        jumlahSiswa: (j['jumlah_siswa'] ?? 0) as int,
      );
}

/// Satu baris rekap GET /kelas/{id}/pengumpulan?modul={id modul}
class RekapSiswa {
  final int siswaId;
  final String nama;
  final String? nis;
  final String status;
  final String? dikumpulkanPada;
  final int? nilai;
  final List<Berkas> berkas;

  const RekapSiswa({required this.siswaId, required this.nama, this.nis, required this.status, this.dikumpulkanPada, this.nilai, this.berkas = const []});

  factory RekapSiswa.dariJson(Map<String, dynamic> j) {
    final s = Map<String, dynamic>.from(j['siswa'] as Map);
    return RekapSiswa(
      siswaId: s['id'] as int,
      nama: s['nama'] as String,
      nis: s['nis'] as String?,
      status: j['status'] as String,
      dikumpulkanPada: j['dikumpulkan_pada'] as String?,
      nilai: j['nilai'] as int?,
      berkas: ((j['berkas'] ?? const []) as List).map((e) => Berkas.dariJson(Map<String, dynamic>.from(e as Map))).toList(),
    );
  }
}

/// Bank soal pretest/post-test. modulNomor 0 = umum. kunci = indeks opsi (0-based).
class Soal {
  final int? id;
  final int modulNomor;
  final String teks;
  final List<String> opsi;
  final int kunci;
  final String untuk; // semua | pre | post
  final bool contoh;
  final bool terkunci;

  const Soal({this.id, required this.modulNomor, required this.teks, required this.opsi, required this.kunci, this.untuk = 'semua', this.contoh = false, this.terkunci = false});

  factory Soal.dariJson(Map<String, dynamic> j) => Soal(
        id: j['id'] as int?,
        modulNomor: j['modul_nomor'] as int,
        teks: j['teks'] as String,
        opsi: ((j['opsi'] ?? const []) as List).map((e) => e.toString()).toList(),
        kunci: j['kunci'] as int,
        untuk: (j['untuk'] ?? 'semua') as String,
        contoh: (j['contoh'] ?? false) as bool,
        terkunci: (j['terkunci'] ?? false) as bool,
      );

  Map<String, dynamic> keJson() => {'teks': teks, 'modul_nomor': modulNomor, 'opsi': opsi, 'kunci': kunci, 'untuk': untuk};
}
