import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Database lokal SQLite (sqflite). Isinya:
/// - cache_json     : salinan balasan API terakhir (daftar modul, detail modul, praktikum) biar tetap bisa dibuka offline
/// - antrian_unggah : foto pengumpulan yang belum terkirim karena sinyal jelek, dikirim ulang otomatis
/// - unduhan        : PDF materi/bacaan yang sudah diunduh ke HP
/// - favorit_cheat  : perintah cheat-sheet yang ditandai bintang
class DbLokal {
  DbLokal._();
  static final DbLokal i = DbLokal._();

  static const _versi = 1;
  Database? _db;

  /// Untuk unit test: pakai database di memori (sqflite_common_ffi).
  String? jalurUji;

  Future<Database> get db async => _db ??= await _buka();

  Future<Database> _buka() async {
    final jalur = jalurUji ?? p.join(await getDatabasesPath(), 'mikronet.db');
    return openDatabase(jalur, version: _versi, onCreate: (d, v) async {
      await d.execute('CREATE TABLE cache_json (kunci TEXT PRIMARY KEY, isi TEXT NOT NULL, diperbarui INTEGER NOT NULL)');
      await d.execute('''CREATE TABLE antrian_unggah (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        modul_id INTEGER NOT NULL,
        butir TEXT NOT NULL,
        jalur TEXT NOT NULL,
        nama TEXT NOT NULL,
        dibuat INTEGER NOT NULL,
        percobaan INTEGER NOT NULL DEFAULT 0,
        galat TEXT
      )''');
      await d.execute('''CREATE TABLE unduhan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        modul_id INTEGER NOT NULL,
        modul_nomor INTEGER NOT NULL,
        jenis TEXT NOT NULL,
        judul TEXT NOT NULL,
        jalur TEXT NOT NULL,
        ukuran INTEGER NOT NULL,
        diunduh INTEGER NOT NULL,
        UNIQUE (modul_id, jenis)
      )''');
      await d.execute('CREATE TABLE favorit_cheat (kunci TEXT PRIMARY KEY, dibuat INTEGER NOT NULL)');
    });
  }

  Future<void> tutup() async {
    await _db?.close();
    _db = null;
  }

  static int get _kini => DateTime.now().millisecondsSinceEpoch;

  // ---------- cache JSON ----------

  Future<void> simpanCache(String kunci, Object isi) async {
    await (await db).insert('cache_json', {'kunci': kunci, 'isi': jsonEncode(isi), 'diperbarui': _kini},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Mengembalikan isi cache (hasil jsonDecode) dan kapan disimpan, atau null kalau belum ada.
  Future<({Object? isi, DateTime waktu})?> ambilCache(String kunci) async {
    final r = await (await db).query('cache_json', where: 'kunci = ?', whereArgs: [kunci]);
    if (r.isEmpty) return null;
    return (isi: jsonDecode(r.first['isi'] as String), waktu: DateTime.fromMillisecondsSinceEpoch(r.first['diperbarui'] as int));
  }

  Future<void> bersihkanCache() async => (await db).delete('cache_json');

  // ---------- antrian unggah ----------

  Future<int> tambahAntrian({required int modulId, required String butir, required String jalur, required String nama}) async =>
      (await db).insert('antrian_unggah', {'modul_id': modulId, 'butir': butir, 'jalur': jalur, 'nama': nama, 'dibuat': _kini});

  Future<List<Map<String, Object?>>> daftarAntrian({int? modulId}) async => (await db).query('antrian_unggah',
      where: modulId == null ? null : 'modul_id = ?', whereArgs: modulId == null ? null : [modulId], orderBy: 'id');

  Future<void> hapusAntrian(int id) async => (await db).delete('antrian_unggah', where: 'id = ?', whereArgs: [id]);

  Future<void> catatGagal(int id, String pesan) async =>
      (await db).rawUpdate('UPDATE antrian_unggah SET percobaan = percobaan + 1, galat = ? WHERE id = ?', [pesan, id]);

  Future<int> jumlahAntrian() async => Sqflite.firstIntValue(await (await db).rawQuery('SELECT COUNT(*) FROM antrian_unggah')) ?? 0;

  // ---------- unduhan PDF ----------

  Future<void> simpanUnduhan({required int modulId, required int modulNomor, required String jenis, required String judul, required String jalur, required int ukuran}) async {
    await (await db).insert(
      'unduhan',
      {'modul_id': modulId, 'modul_nomor': modulNomor, 'jenis': jenis, 'judul': judul, 'jalur': jalur, 'ukuran': ukuran, 'diunduh': _kini},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, Object?>?> cariUnduhan(int modulId, String jenis) async {
    final r = await (await db).query('unduhan', where: 'modul_id = ? AND jenis = ?', whereArgs: [modulId, jenis]);
    return r.isEmpty ? null : r.first;
  }

  Future<List<Map<String, Object?>>> daftarUnduhan() async => (await db).query('unduhan', orderBy: 'modul_nomor, jenis');

  Future<void> hapusUnduhan(int id) async => (await db).delete('unduhan', where: 'id = ?', whereArgs: [id]);

  // ---------- favorit cheat-sheet ----------

  Future<Set<String>> favorit() async => (await (await db).query('favorit_cheat')).map((r) => r['kunci'] as String).toSet();

  /// Tandai/lepas bintang. Mengembalikan status baru.
  Future<bool> ubahFavorit(String kunci) async {
    final d = await db;
    final ada = await d.query('favorit_cheat', where: 'kunci = ?', whereArgs: [kunci]);
    if (ada.isNotEmpty) {
      await d.delete('favorit_cheat', where: 'kunci = ?', whereArgs: [kunci]);
      return false;
    }
    await d.insert('favorit_cheat', {'kunci': kunci, 'dibuat': _kini});
    return true;
  }
}
