import '../../core/api_client.dart';
import '../../data/db_lokal.dart';
import '../../data/model/modul.dart';

// hasil ambil data. waktuCache keisi kalau datanya dari cache (lagi offline)
class HasilModul<T> {
  final T data;
  final DateTime? waktuCache;

  const HasilModul(this.data, [this.waktuCache]);

  bool get offline => waktuCache != null;
}

// ambil modul dari api, simpan ke cache sqlite biar bisa dibuka offline
class ModulLayanan {
  const ModulLayanan();

  Future<HasilModul<List<Modul>>> daftar() => _ambil(
        '/modul',
        'modul_daftar',
        (d) => (d as List).map((e) => Modul.dariJson(Map<String, dynamic>.from(e as Map))).toList(),
      );

  Future<HasilModul<Modul>> detail(int id) => _ambil(
        '/modul/$id',
        'modul_$id',
        (d) => Modul.dariJson(Map<String, dynamic>.from(d as Map)),
      );

  // online -> simpan cache, offline -> pakai cache kalau ada
  Future<HasilModul<T>> _ambil<T>(String jalur, String kunci, T Function(Object? d) ubah) async {
    try {
      final j = await Api.i.get(jalur);
      final data = j['data'];
      final hasil = ubah(data);
      await DbLokal.i.simpanCache(kunci, data as Object);
      return HasilModul(hasil);
    } on ApiException catch (e) {
      if (!e.offline) rethrow;
      final c = await DbLokal.i.ambilCache(kunci);
      if (c == null) rethrow;
      return HasilModul(ubah(c.isi), c.waktu);
    }
  }
}
