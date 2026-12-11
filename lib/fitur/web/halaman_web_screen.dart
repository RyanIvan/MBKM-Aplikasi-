import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/api_client.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';

/// Membuka halaman web MIKRO-NET (simulasi, LKPD, refleksi) di dalam aplikasi, langsung
/// dalam keadaan login: aplikasi minta tautan masuk sekali pakai lewat POST /tautan-web,
/// lalu tautan itu dibuka di WebView. Skor dan jawaban tersimpan oleh web seperti biasa.
class HalamanWebScreen extends StatefulWidget {
  const HalamanWebScreen({super.key, required this.judul, required this.alamat});

  final String judul;

  /// Jalur di situs web, mis. "/modul/3/simulasi".
  final String alamat;

  /// Hapus sesi web yang tersimpan di WebView (dipanggil saat keluar dari aplikasi).
  static Future<void> lupakanSesi() async {
    try {
      await WebViewCookieManager().clearCookies();
    } catch (_) {}
  }

  @override
  State<HalamanWebScreen> createState() => _HalamanWebScreenState();
}

class _HalamanWebScreenState extends State<HalamanWebScreen> {
  WebViewController? _web;
  String? _galat;
  int _muat = 0; // persen pemuatan halaman

  @override
  void initState() {
    super.initState();
    _buka();
  }

  Future<void> _buka() async {
    setState(() => _galat = null);
    try {
      final j = await Api.i.post('/tautan-web', {'ke': widget.alamat});
      final url = (j['data'] as Map)['url'] as String;
      final web = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Warna.latar)
        ..setNavigationDelegate(
          NavigationDelegate(
            onProgress: (p) {
              if (mounted) setState(() => _muat = p);
            },
          ),
        )
        ..loadRequest(Uri.parse(url));
      if (mounted) setState(() => _web = web);
    } catch (e) {
      if (mounted) setState(() => _galat = teksGalat(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final web = _web;
    return PopScope(
      canPop: false,
      // tombol kembali: mundur di riwayat web dulu, baru tutup halaman
      onPopInvokedWithResult: (sudah, _) async {
        if (sudah) return;
        final nav = Navigator.of(context);
        if (web != null && await web.canGoBack()) {
          await web.goBack();
        } else {
          nav.pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.judul),
          actions: [if (web != null) IconButton(tooltip: 'Muat ulang', onPressed: web.reload, icon: const Icon(Icons.refresh_rounded))],
          bottom: _muat > 0 && _muat < 100
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(3),
                  child: LinearProgressIndicator(value: _muat / 100, minHeight: 3, backgroundColor: Colors.transparent, color: Warna.aksen),
                )
              : null,
        ),
        body: _galat != null
            ? Gagal(pesan: _galat!, cobaLagi: _buka)
            : web == null
            ? const Memuat()
            : WebViewWidget(controller: web),
      ),
    );
  }
}
