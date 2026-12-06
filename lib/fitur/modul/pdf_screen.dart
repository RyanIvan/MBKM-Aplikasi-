import 'dart:io';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../core/tema.dart';
import '../../core/ui.dart';

/// Penampil PDF (slide materi / bahan bacaan) dari berkas di HP.
class PdfScreen extends StatefulWidget {
  const PdfScreen({super.key, required this.judul, required this.jalurBerkas});

  final String judul;
  final String jalurBerkas;

  @override
  State<PdfScreen> createState() => _PdfScreenState();
}

class _PdfScreenState extends State<PdfScreen> {
  int? _halaman;
  int? _total;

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
                onViewerReady: (dok, _) => setState(() => _total = dok.pages.length),
                onPageChanged: (n) => setState(() => _halaman = n),
                errorBannerBuilder: (context, galat, _, _) =>
                    Gagal(pesan: 'PDF tidak bisa dibuka. Mungkin berkasnya rusak, coba unduh ulang.\n($galat)'),
              ),
            ),
    );
  }
}
