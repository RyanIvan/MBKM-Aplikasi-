import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/api_client.dart';
import '../../core/sesi.dart';
import '../../data/db_lokal.dart';

/// Antrian unggah foto pengumpulan yang gagal terkirim karena sinyal jelek.
/// Berkas disalin ke folder aplikasi, lalu dikirim ulang waktu aplikasi dibuka / online lagi.
class AntrianUnggah {
  AntrianUnggah._();

  // Badge Jumlah Antrian
  static final ValueNotifier<int> jumlah = ValueNotifier(0);

  // Pesan Galat Terakhir (409/422 dari server, berkasnya sudah dibuang dari antrian)
  static final ValueNotifier<String?> pesanGagal = ValueNotifier(null);

  static bool _jalan = false;

  static Future<void> perbaruiJumlah() async {
    jumlah.value = await DbLokal.i.jumlahAntrian();
  }

  /// Simpan salinan berkas lalu catat di database lokal.
  static Future<void> tambah({required int modulId, required String butir, required File berkas}) async {
    // Salin Ke Folder Antrian
    final dok = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(dok.path, 'antrian'));
    await folder.create(recursive: true);
    final nama = p.basename(berkas.path);
    final tujuan = p.join(folder.path, '${DateTime.now().millisecondsSinceEpoch}_$nama');
    await berkas.copy(tujuan);

    await DbLokal.i.tambahAntrian(modulId: modulId, butir: butir, jalur: tujuan, nama: nama);
    await perbaruiJumlah();
  }

  /// Baris antrian milik satu butir (buat ditampilkan "menunggu sinyal").
  static Future<List<Map<String, Object?>>> daftar({required int modulId, required String butir}) async =>
      (await DbLokal.i.daftarAntrian(modulId: modulId)).where((r) => r['butir'] == butir).toList();

  /// Batalkan satu item antrian.
  static Future<void> batal(int id, String jalur) async {
    await DbLokal.i.hapusAntrian(id);
    await _buang(jalur);
    await perbaruiJumlah();
  }

  /// Kosongkan semua antrian (dipakai waktu keluar akun, biar foto tidak ikut ke akun lain).
  static Future<void> kosongkan() async {
    for (final r in await DbLokal.i.daftarAntrian()) {
      await DbLokal.i.hapusAntrian(r['id'] as int);
      await _buang(r['jalur'] as String);
    }
    await perbaruiJumlah();
  }

  /// Kirim semua isi antrian. Mengembalikan jumlah yang berhasil.
  static Future<int> prosesSemua() async {
    if (_jalan || !Sesi.i.masuk) return 0;
    _jalan = true;
    var berhasil = 0;
    try {
      for (final r in await DbLokal.i.daftarAntrian()) {
        final id = r['id'] as int;
        final jalur = r['jalur'] as String;
        final berkas = File(jalur);

        // Berkas Salinan Hilang
        if (!await berkas.exists()) {
          await DbLokal.i.hapusAntrian(id);
          continue;
        }

        try {
          await Api.i.unggah('/modul/${r['modul_id']}/pengumpulan/berkas',
              namaField: 'berkas', berkas: berkas, medan: {'butir': r['butir'] as String}, namaBerkas: r['nama'] as String?);
          await DbLokal.i.hapusAntrian(id);
          await _buang(jalur);
          berhasil++;
        } on ApiException catch (e) {
          // Masih Offline / Token Ditolak, Coba Lagi Nanti
          if (e.offline || e.kode == 401) break;

          await DbLokal.i.catatGagal(id, e.pesan);
          // Ditolak Server, Buang Biar Antrian Tidak Macet
          if (e.kode == 409 || e.kode == 422) {
            pesanGagal.value = '${r['nama']}: ${e.pesan}';
            await DbLokal.i.hapusAntrian(id);
            await _buang(jalur);
          }
        }
      }
    } finally {
      _jalan = false;
      await perbaruiJumlah();
    }
    return berhasil;
  }

  static Future<void> _buang(String jalur) async {
    try {
      final f = File(jalur);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
