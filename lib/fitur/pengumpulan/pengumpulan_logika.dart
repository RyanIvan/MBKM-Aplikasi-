import '../../core/api_client.dart';
import '../../data/db_lokal.dart';
import '../../data/model/pengumpulan.dart';

/// Panggilan API pengumpulan + cache offline.
class PengumpulanLogika {
  PengumpulanLogika(this.modulId);

  final int modulId;

  String get _jalur => '/modul/$modulId/pengumpulan';
  String get _kunciCache => 'pengumpulan_$modulId';
  String get _kunciDraf => 'draf_pengumpulan_$modulId'; // isian yg gagal disimpan krn offline

  /// Ambil form. Kalau offline & ada cache, balikin cache + waktunya.
  Future<({Pengumpulan data, DateTime? offline})> muat() async {
    try {
      final j = await Api.i.get(_jalur);
      await DbLokal.i.simpanCache(_kunciCache, j['data'] as Object);
      return (data: _baca(j['data']), offline: null);
    } on ApiException catch (e) {
      if (!e.offline) rethrow;
      final c = await DbLokal.i.ambilCache(_kunciCache);
      if (c == null) rethrow;
      return (data: _baca(c.isi), offline: c.waktu);
    }
  }

  Future<Pengumpulan> simpan(Map<String, String> jawaban) async {
    final j = await Api.i.put(_jalur, {'jawaban': jawaban});
    await DbLokal.i.simpanCache(_kunciCache, j['data'] as Object);
    await simpanDrafLokal(const {}); // sudah aman di server
    return _baca(j['data']);
  }

  Future<Pengumpulan> kirim() async {
    final j = await Api.i.post('$_jalur/kirim');
    await DbLokal.i.simpanCache(_kunciCache, j['data'] as Object);
    return _baca(j['data']);
  }

  Future<void> simpanDrafLokal(Map<String, String> jawaban) => DbLokal.i.simpanCache(_kunciDraf, jawaban);

  Future<Map<String, String>> drafLokal() async {
    final c = await DbLokal.i.ambilCache(_kunciDraf);
    if (c?.isi is! Map) return {};
    return (c!.isi as Map).map((k, v) => MapEntry(k.toString(), v.toString()));
  }

  Pengumpulan _baca(Object? o) => Pengumpulan.dariJson(Map<String, dynamic>.from(o as Map));
}
