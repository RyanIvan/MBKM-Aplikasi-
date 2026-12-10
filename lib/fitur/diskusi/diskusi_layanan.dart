import '../../core/api_client.dart';
import '../../data/db_lokal.dart';
import '../../data/model/diskusi.dart';
import '../../data/model/modul.dart';

/// Pilihan ruang untuk menulis topik: 'umum' (semua kelas) atau id kelas.
class RuangDiskusi {
  final String id;
  final String nama;

  const RuangDiskusi(this.id, this.nama);

  static const umum = RuangDiskusi('umum', 'Semua kelas');
}

/// Satu halaman daftar topik dari GET /diskusi.
class HalamanDiskusi {
  final List<Topik> topik;
  final int total;
  final List<RuangDiskusi> ruang;
  final DateTime? offline; // terisi kalau ini data cache

  const HalamanDiskusi({required this.topik, required this.total, required this.ruang, this.offline});
}

/// Semua panggilan API ruang diskusi dikumpulkan di sini biar layar tetap ringkas.
class DiskusiLayanan {
  DiskusiLayanan._();

  static const _kunciDaftar = 'diskusi_daftar';

  static Map<String, dynamic> _peta(Object? o) => Map<String, dynamic>.from(o as Map);

  // Mengubah balasan JSON daftar topik menjadi objek HalamanDiskusi.
  static HalamanDiskusi _bacaDaftar(Map<String, dynamic> j, {DateTime? offline}) => HalamanDiskusi(
        topik: (j['data'] as List).map((e) => Topik.dariJson(_peta(e))).toList(),
        total: (j['total'] ?? 0) as int,
        ruang: ((j['ruang'] ?? const []) as List).map((e) => RuangDiskusi(_peta(e)['id'].toString(), _peta(e)['nama'].toString())).toList(),
        offline: offline,
      );

  // Mengambil daftar topik; halaman pertama tanpa saringan disimpan supaya bisa dibuka offline.
  static Future<HalamanDiskusi> daftar({String? status, String q = '', int hal = 1, int? modulId}) async {
    final query = {
      'hal': '$hal',
      if (modulId != null) 'modul': '$modulId',
      'status': ?status,
      if (q.trim().isNotEmpty) 'q': q.trim(),
    };
    final bisaCache = status == null && q.trim().isEmpty && hal == 1 && modulId == null;
    try {
      final j = await Api.i.get('/diskusi', query: query);
      if (bisaCache) await DbLokal.i.simpanCache(_kunciDaftar, j);
      return _bacaDaftar(j);
    } on ApiException catch (e) {
      if (!e.offline || !bisaCache) rethrow;
      final c = await DbLokal.i.ambilCache(_kunciDaftar);
      if (c == null) rethrow;
      return _bacaDaftar(_peta(c.isi), offline: c.waktu);
    }
  }

  // Mengambil satu topik beserta balasannya, dengan cadangan cache saat offline.
  static Future<({Topik topik, DateTime? offline})> detail(int id) async {
    final kunci = 'diskusi_$id';
    try {
      final j = await Api.i.get('/diskusi/$id');
      await DbLokal.i.simpanCache(kunci, j['data'] as Object);
      return (topik: Topik.dariJson(_peta(j['data'])), offline: null);
    } on ApiException catch (e) {
      if (!e.offline) rethrow;
      final c = await DbLokal.i.ambilCache(kunci);
      if (c == null) rethrow;
      return (topik: Topik.dariJson(_peta(c.isi)), offline: c.waktu);
    }
  }

  // Membuat topik baru dan mengembalikan topik yang dibuat server.
  static Future<Topik> buat({required String judul, required String isi, required String ruang, int? modulId}) async {
    final j = await Api.i.post('/diskusi', {
      'judul': judul.trim(),
      'isi': isi.trim(),
      'ruang': ruang,
      'modul_id': ?modulId,
    });
    return Topik.dariJson(_peta(j['data']));
  }

  // Mengirim balasan ke sebuah topik.
  static Future<void> balas(int topikId, String isi) async {
    await Api.i.post('/diskusi/$topikId/balas', {'isi': isi.trim()});
  }

  // Menekan tombol "Saya juga ingin tahu"; hasilnya status ikut yang baru.
  static Future<bool> ikut(int topikId) async {
    final j = await Api.i.post('/diskusi/$topikId/ikut');
    return (_peta(j['data'])['ikut'] ?? false) as bool;
  }

  // Mengambil modul yang sudah terbit untuk pilihan modul saat bertanya (khusus siswa).
  static Future<List<Modul>> modulTerbit() async {
    final j = await Api.i.get('/modul');
    return (j['data'] as List).map((e) => Modul.dariJson(_peta(e))).where((m) => m.terbit).toList();
  }
}
