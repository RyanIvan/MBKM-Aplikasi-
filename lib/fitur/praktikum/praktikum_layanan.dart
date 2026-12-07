import '../../core/api_client.dart';
import '../../data/db_lokal.dart';
import '../../data/model/praktikum.dart';

class PraktikumLayanan {
  const PraktikumLayanan();

  String _kunci(int modulId) => 'praktikum_$modulId';

  // --- ambil panduan (cache buat offline) ---
  // waktuCache != null artinya data dari cache
  Future<({Praktikum data, DateTime? waktuCache})> ambil(int modulId) async {
    try {
      final j = await Api.i.get('/modul/$modulId/praktikum');
      final d = Map<String, dynamic>.from(j['data'] as Map);
      final p = Praktikum.dariJson(d);
      await DbLokal.i.simpanCache(_kunci(modulId), d);
      return (data: p, waktuCache: null);
    } on ApiException catch (e) {
      if (!e.offline) rethrow;
      final c = await DbLokal.i.ambilCache(_kunci(modulId));
      if (c == null) rethrow;
      return (data: Praktikum.dariJson(Map<String, dynamic>.from(c.isi as Map)), waktuCache: c.waktu);
    }
  }

  // --- simpan kemajuan ---
  // server cuma nyimpan yang paling jauh, mundur ditolak
  Future<KemajuanPraktikum> catat(int modulId, {int? langkah, bool selesai = false}) async {
    final j = await Api.i.patch('/modul/$modulId/praktikum', {
      'langkah': ?langkah,
      if (selesai) 'selesai': true,
    });
    final k = Map<String, dynamic>.from(j['data'] as Map);
    // kemajuan di cache ikut diperbarui biar pas offline mulainya pas
    final c = await DbLokal.i.ambilCache(_kunci(modulId));
    if (c?.isi is Map) {
      final isi = Map<String, dynamic>.from(c!.isi as Map)..['kemajuan'] = k;
      await DbLokal.i.simpanCache(_kunci(modulId), isi);
    }
    return KemajuanPraktikum.dariJson(k);
  }
}
