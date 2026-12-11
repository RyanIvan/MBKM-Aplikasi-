import 'dart:io';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api_client.dart';
import '../../core/sesi.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';

/// Penampil PDF (slide materi / bahan bacaan) dari berkas di HP.
/// Untuk slide materi, halaman terjauh yang dibaca dilaporkan ke server supaya langkah Materi bisa selesai dari HP.
class PdfScreen extends StatefulWidget {
  const PdfScreen({super.key, required this.judul, required this.jalurBerkas, this.modulId, this.jenis});

  final String judul;
  final String jalurBerkas;
  final int? modulId;
  final String? jenis;

  @override
  State<PdfScreen> createState() => _PdfScreenState();
}

class _PdfScreenState extends State<PdfScreen> {
  int? _halaman;
  int? _total;
  int _terjauh = 0;
  int _terkirim = 0;
  DateTime _kirimTerakhir = DateTime(2000);

  bool get _lapor => widget.jenis == 'materi' && widget.modulId != null;
  String get _kunci => 'materi_hal_${Sesi.i.pengguna?.id}_${widget.modulId}';

  // Halaman terjauh disimpan di HP dulu, jadi yang dibaca di lab tanpa sinyal tetap terkirim saat online.
  Future<void> _catat(int n, {bool paksa = false}) async {
    if (!_lapor || _total == null) return;
    final p = await SharedPreferences.getInstance();
    _terjauh = [n, _terjauh, p.getInt(_kunci) ?? 0].reduce((a, b) => a > b ? a : b).clamp(0, _total!);
    await p.setInt(_kunci, _terjauh);
    final jeda = DateTime.now().difference(_kirimTerakhir).inSeconds;
    if (_terjauh <= _terkirim || (!paksa && jeda < 3 && _terjauh < _total!)) return;
    _kirimTerakhir = DateTime.now();
    try {
      await Api.i.patch('/modul/${widget.modulId}/materi', {'halaman': _terjauh, 'total': _total});
      _terkirim = _terjauh;
    } on ApiException {
      // offline atau ditolak: dicoba lagi saat halaman berganti atau PDF dibuka lagi
    }
  }

  @override
  void dispose() {
    if (_terjauh > _terkirim) _catat(_terjauh, paksa: true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ada = File(widget.jalurBerkas).existsSync();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.judul, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (_total != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text('${_halaman ?? 1} / $_total', style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
        ],
      ),
      body: !ada
          ? const Gagal(pesan: 'Berkas PDF tidak ditemukan. Coba unduh ulang dari halaman modul.')
          : PdfViewer.file(
              widget.jalurBerkas,
              params: PdfViewerParams(
                backgroundColor: Warna.latar,
                onViewerReady: (dok, _) {
                  setState(() => _total = dok.pages.length);
                  _catat(1, paksa: true);
                },
                onPageChanged: (n) {
                  setState(() => _halaman = n);
                  if (n != null) _catat(n);
                },
                errorBannerBuilder: (context, galat, _, _) => Gagal(pesan: 'PDF tidak bisa dibuka. Mungkin berkasnya rusak, coba unduh ulang.\n($galat)'),
              ),
            ),
    );
  }
}
