import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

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
  bool _penuh = false; // game sedang tampil layar penuh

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
      final android = web.platform;
      if (android is AndroidWebViewController) {
        await android.setCustomWidgetCallbacks(onShowCustomWidget: _masukPenuh, onHideCustomWidget: _keluarPenuh);
      }
      if (mounted) setState(() => _web = web);
    } catch (e) {
      if (mounted) setState(() => _galat = teksGalat(e));
    }
  }

  /// Tombol "Layar penuh" di halaman web: tampilan game menutupi seluruh layar dan bilah status HP
  /// disembunyikan supaya jam dan ikonnya tidak menimpa kepala game.
  void _masukPenuh(Widget tampilan, void Function() tutup) {
    if (!mounted) return tutup();
    _penuh = true;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        // tombol kembali HP: minta web keluar dari layar penuh, nanti _keluarPenuh yang menutup
        pageBuilder: (_, _, _) => PopScope(
          canPop: false,
          onPopInvokedWithResult: (sudah, _) {
            if (!sudah) tutup();
          },
          child: Scaffold(backgroundColor: Colors.black, body: tampilan),
        ),
      ),
    );
  }

  void _keluarPenuh() {
    if (!_penuh) return;
    _penuh = false;
    _bilahStatus();
    if (mounted) Navigator.of(context).pop();
  }

  void _bilahStatus() => SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: SystemUiOverlay.values);

  @override
  void dispose() {
    if (_penuh) _bilahStatus();
    super.dispose();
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
