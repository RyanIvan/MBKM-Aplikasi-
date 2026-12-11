import 'dart:async';

import 'package:flutter/material.dart';

import 'core/api_client.dart';
import 'core/notif.dart';
import 'core/rute.dart';
import 'core/sesi.dart';
import 'core/tema.dart';
import 'fitur/unggah/antrian_unggah.dart';
import 'screens/dashboard_screen.dart';
import 'screens/login_screen.dart';
import 'screens/pembuka_screen.dart';
import 'fitur/web/halaman_web_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Sesi.i.muat();
  await Notif.siapkan();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  Timer? _cobaKirim;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // token kedaluwarsa / dicabut (mis. sandi diganti di web) -> balik ke halaman masuk
    Api.i.saatTidakSah = () async {
      await Notif.hentikanLatar();
      await Sesi.i.hapus();
      await HalamanWebScreen.lupakanSesi(); // sesi web di WebView ikut dihapus
      navigatorKey.currentState?.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
    };
    Notif.saatDiketuk = bukaTautan;
    if (Sesi.i.masuk) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _segarkan(awal: true));
    }
    // Selama aplikasi terbuka dan masih ada foto antre, coba kirim tiap 20 detik
    // (sinyal bisa balik kapan saja tanpa aplikasi ditutup-buka).
    _cobaKirim = Timer.periodic(const Duration(seconds: 20), (_) {
      if (Sesi.i.masuk && AntrianUnggah.jumlah.value > 0) AntrianUnggah.prosesSemua().catchError((_) => 0);
    });
  }

  @override
  void dispose() {
    _cobaKirim?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && Sesi.i.masuk) {
      _segarkan();
    }
  }

  /// Tiap aplikasi dibuka: cek notifikasi baru + kirim foto yang masih antre.
  Future<void> _segarkan({bool awal = false}) async {
    if (awal) {
      await Notif.mulaiLatar();
      await Notif.cekPembuka();
    }
    try {
      await Notif.cekSekarang();
    } catch (_) {}
    try {
      await AntrianUnggah.prosesSemua();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'MIKRONET',
      theme: temaMikronet(),
      home: PembukaScreen(tujuan: Sesi.i.masuk ? const DashboardScreen() : const LoginScreen()),
    );
  }
}
