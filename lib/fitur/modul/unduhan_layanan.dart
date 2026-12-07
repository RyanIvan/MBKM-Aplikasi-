import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/api_client.dart';
import '../../data/db_lokal.dart';
import '../../data/model/modul.dart';

/// Satu baris tabel `unduhan` (PDF yang sudah disimpan di HP).
class BerkasUnduhan {
  final int id;
  final int modulId;
  final int modulNomor;
  final String jenis;
  final String judul;
  final String jalur;
  final int ukuran;
  final DateTime diunduh;

  const BerkasUnduhan({
    required this.id,
    required this.modulId,
    required this.modulNomor,
    required this.jenis,
    required this.judul,
    required this.jalur,
    required this.ukuran,
    required this.diunduh,
  });

  factory BerkasUnduhan.dariBaris(Map<String, Object?> r) => BerkasUnduhan(
        id: r['id'] as int,
        modulId: r['modul_id'] as int,
        modulNomor: r['modul_nomor'] as int,
        jenis: r['jenis'] as String,
        judul: r['judul'] as String,
        jalur: r['jalur'] as String,
        ukuran: r['ukuran'] as int,
        diunduh: DateTime.fromMillisecondsSinceEpoch(r['diunduh'] as int),
      );

  /// "Slide materi" / "Bahan bacaan".
  String get namaJenis => UnduhanLayanan.namaJenis(jenis);
}

/// Urusan PDF materi & bacaan: baca langsung, unduh untuk offline, hapus.
class UnduhanLayanan {
  const UnduhanLayanan();

  /// Naik tiap ada unduhan baru/dihapus, biar tab Unduhan ikut muat ulang.
  static final perubahan = ValueNotifier<int>(0);

  static String namaJenis(String jenis) => jenis == 'bacaan' ? 'Bahan bacaan' : 'Slide materi';

  /// "820 KB" / "2,4 MB".
  static String ukuranTeks(int bita) {
    if (bita < 1024 * 1024) return '${(bita / 1024).ceil()} KB';
    return '${(bita / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} MB';
  }

  /// URL PDF sesuai jenis, null kalau modul tidak punya dokumen itu.
  static String? urlDari(Modul modul, String jenis) => jenis == 'bacaan' ? modul.bacaanUrl : modul.materiUrl;

  static String _namaBerkas(Modul modul, String jenis) => 'modul-${modul.nomor}-$jenis.pdf';

  /// Unduh PDF ke folder dokumen aplikasi lalu catat di database. Mengembalikan jalur berkasnya.
  Future<String> unduh(Modul modul, String jenis) async {
    final url = urlDari(modul, jenis);
    if (url == null) throw ApiException(404, '${namaJenis(jenis)} untuk modul ini belum tersedia.');
    final isi = await Api.i.unduh(url);
    final folder = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'pdf'));
    await folder.create(recursive: true);
    final berkas = File(p.join(folder.path, _namaBerkas(modul, jenis)));
    await berkas.writeAsBytes(isi, flush: true);
    await DbLokal.i.simpanUnduhan(
      modulId: modul.id,
      modulNomor: modul.nomor,
      jenis: jenis,
      judul: modul.judul,
      jalur: berkas.path,
      ukuran: isi.length,
    );
    perubahan.value++;
    return berkas.path;
  }

  /// Jalur PDF yang sudah diunduh, atau null. Baris yang berkasnya hilang ikut dibersihkan.
  Future<String?> jalurLokal(int modulId, String jenis) async {
    final r = await DbLokal.i.cariUnduhan(modulId, jenis);
    if (r == null) return null;
    final jalur = r['jalur'] as String;
    if (await File(jalur).exists()) return jalur;
    await DbLokal.i.hapusUnduhan(r['id'] as int);
    perubahan.value++;
    return null;
  }

  /// Berkas untuk dibaca: pakai yang lokal kalau ada (bisa offline),
  /// kalau belum diunduh ambil ke folder sementara saja.
  Future<String> berkasBaca(Modul modul, String jenis) async {
    final lokal = await jalurLokal(modul.id, jenis);
    if (lokal != null) return lokal;
    final url = urlDari(modul, jenis);
    if (url == null) throw ApiException(404, '${namaJenis(jenis)} untuk modul ini belum tersedia.');
    final isi = await Api.i.unduh(url);
    final berkas = File(p.join((await getTemporaryDirectory()).path, _namaBerkas(modul, jenis)));
    await berkas.writeAsBytes(isi, flush: true);
    return berkas.path;
  }

  Future<List<BerkasUnduhan>> daftar() async =>
      (await DbLokal.i.daftarUnduhan()).map(BerkasUnduhan.dariBaris).toList();

  /// Hapus berkas PDF dan barisnya di database.
  Future<void> hapus(int id) async {
    final semua = await daftar();
    for (final b in semua.where((b) => b.id == id)) {
      final f = File(b.jalur);
      if (await f.exists()) await f.delete();
    }
    await DbLokal.i.hapusUnduhan(id);
    perubahan.value++;
  }
}
