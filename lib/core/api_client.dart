import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'konfig.dart';
import 'sesi.dart';

/// Galat dari server ({"ok":false,"pesan":...,"galat":{...}}) atau dari jaringan (kode 0).
class ApiException implements Exception {
  final int kode;
  final String pesan;
  final Map<String, dynamic> galat;

  ApiException(this.kode, this.pesan, [this.galat = const {}]);

  bool get offline => kode == 0;

  @override
  String toString() => pesan;
}

/// Klien REST API v1 web MIKRO-NET (lihat docs/API.md di repo web).
/// Semua balasan berbentuk {"ok":true,"data":...}; method di sini mengembalikan isi JSON utuh,
/// jadi pemanggil ambil ['data'] (dan kunci tambahan seperti 'total' / 'belum_dibaca' kalau perlu).
class Api {
  Api._();
  static final Api i = Api._();

  static const _batasWaktu = Duration(seconds: 20);

  /// Dipanggil saat token ditolak (401): aplikasi menghapus sesi lalu kembali ke halaman masuk.
  void Function()? saatTidakSah;

  http.Client _klien = http.Client();

  /// Untuk unit test.
  set klien(http.Client k) => _klien = k;

  Future<Uri> _uri(String jalur, [Map<String, String>? query]) async {
    final dasar = await Konfig.url();
    final u = Uri.parse('$dasar/api/v1$jalur');
    return query == null || query.isEmpty ? u : u.replace(queryParameters: {...u.queryParameters, ...query});
  }

  Map<String, String> _kepala({bool json = false}) => {
        'Accept': 'application/json',
        if (json) 'Content-Type': 'application/json; charset=utf-8',
        if (Sesi.i.token != null) 'Authorization': 'Bearer ${Sesi.i.token}',
      };

  Future<Map<String, dynamic>> get(String jalur, {Map<String, String>? query}) async {
    Future<http.Response> minta() async => _klien.get(await _uri(jalur, query), headers: _kepala());
    final r = await _kirim(minta);
    try {
      return _olah(r);
    } on ApiException catch (e) {
      // Sinyal jelek bisa memotong balasan di tengah jalan (kode 200 tapi JSON tidak utuh).
      // GET aman diulang, jadi coba sekali lagi sebelum menyerah.
      if (e.kode != 200) rethrow;
      return _olah(await _kirim(minta));
    }
  }

  Future<Map<String, dynamic>> post(String jalur, [Object? isi]) async =>
      _olah(await _kirim(() async => _klien.post(await _uri(jalur), headers: _kepala(json: true), body: jsonEncode(isi ?? {}))));

  Future<Map<String, dynamic>> put(String jalur, Object isi) async =>
      _olah(await _kirim(() async => _klien.put(await _uri(jalur), headers: _kepala(json: true), body: jsonEncode(isi))));

  Future<Map<String, dynamic>> patch(String jalur, [Object? isi]) async =>
      _olah(await _kirim(() async => _klien.patch(await _uri(jalur), headers: _kepala(json: true), body: jsonEncode(isi ?? {}))));

  Future<Map<String, dynamic>> delete(String jalur) async =>
      _olah(await _kirim(() async => _klien.delete(await _uri(jalur), headers: _kepala())));

  /// Unggah satu berkas (multipart). [medan] berisi field teks lain, mis. {'butir': 'f_ping'}.
  /// [namaBerkas] dipakai kalau berkasnya salinan (mis. dari antrian) dan nama aslinya beda.
  Future<Map<String, dynamic>> unggah(String jalur,
      {required String namaField, required File berkas, Map<String, String> medan = const {}, String? namaBerkas}) async {
    final pembaca = await berkas.open();
    final kepala = await pembaca.read(12);
    await pembaca.close();
    final nama = namaSesuaiIsi(namaBerkas ?? berkas.uri.pathSegments.last, kepala);
    return _olah(await _kirim(() async {
      final req = http.MultipartRequest('POST', await _uri(jalur))
        ..headers.addAll(_kepala())
        ..fields.addAll(medan)
        ..files.add(await http.MultipartFile.fromPath(namaField, berkas.path, filename: nama));
      return http.Response.fromStream(await _klien.send(req));
    }, batas: const Duration(minutes: 2)));
  }

  /// Foto dari galeri yang dikecilkan image_picker bisa berubah isi (mis. PNG jadi JPEG)
  /// tapi namanya tetap "scaled_xxx.png". Server mencocokkan isi dengan ekstensi,
  /// jadi ekstensi disesuaikan dengan isi asli berkas dan awalan "scaled_" dibuang.
  static String namaSesuaiIsi(String nama, List<int> kepala) {
    if (nama.startsWith('scaled_')) nama = nama.substring(7);
    String? jenis;
    if (kepala.length >= 3 && kepala[0] == 0xFF && kepala[1] == 0xD8 && kepala[2] == 0xFF) {
      jenis = 'jpg';
    } else if (kepala.length >= 4 && kepala[0] == 0x89 && kepala[1] == 0x50 && kepala[2] == 0x4E && kepala[3] == 0x47) {
      jenis = 'png';
    } else if (kepala.length >= 12 && String.fromCharCodes(kepala.sublist(0, 4)) == 'RIFF' && String.fromCharCodes(kepala.sublist(8, 12)) == 'WEBP') {
      jenis = 'webp';
    }
    if (jenis == null) return nama;
    final titik = nama.lastIndexOf('.');
    final dasar = titik > 0 ? nama.substring(0, titik) : nama;
    final lama = titik > 0 ? nama.substring(titik + 1).toLowerCase() : '';
    if (lama == jenis || (jenis == 'jpg' && lama == 'jpeg')) return nama;
    return '$dasar.$jenis';
  }

  /// Ambil berkas biner (PDF materi/bacaan, foto pengumpulan). [url] boleh jalur API atau URL lengkap dari server.
  Future<Uint8List> unduh(String url) async {
    final uri = url.startsWith('http') ? Uri.parse(url) : await _uri(url);
    final r = await _kirim(() => _klien.get(uri, headers: _kepala()), batas: const Duration(minutes: 2));
    if (r.statusCode != 200) {
      _olah(r); // lempar galatnya
    }
    return r.bodyBytes;
  }

  Future<http.Response> _kirim(Future<http.Response> Function() aksi, {Duration batas = _batasWaktu}) async {
    try {
      return await aksi().timeout(batas);
    } on SocketException {
      throw ApiException(0, 'Tidak ada koneksi ke server. Cek internet kamu.');
    } on TimeoutException {
      throw ApiException(0, 'Server terlalu lama menjawab. Coba lagi.');
    } on http.ClientException {
      throw ApiException(0, 'Koneksi ke server terputus.');
    } on HandshakeException {
      throw ApiException(0, 'Koneksi aman (HTTPS) ke server gagal.');
    }
  }

  Map<String, dynamic> _olah(http.Response r) {
    if (r.statusCode == 204) {
      return const {'ok': true};
    }
    Map<String, dynamic> j;
    try {
      j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(r.statusCode, 'Balasan server tidak bisa dibaca (kode ${r.statusCode}). Cek alamat server.');
    }
    if (r.statusCode >= 200 && r.statusCode < 300 && j['ok'] == true) {
      return j;
    }
    if (r.statusCode == 401 && Sesi.i.token != null) {
      saatTidakSah?.call();
    }
    final galat = j['galat'] is Map ? Map<String, dynamic>.from(j['galat'] as Map) : <String, dynamic>{};
    throw ApiException(r.statusCode, (j['pesan'] ?? 'Terjadi kesalahan (kode ${r.statusCode}).').toString(), galat);
  }
}
