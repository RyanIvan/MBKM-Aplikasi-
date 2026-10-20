import 'dart:async';

import 'package:flutter/material.dart';

import 'core/api_client.dart';
import 'core/rute.dart';
import 'core/sesi.dart';
import 'core/tema.dart';
import 'screens/dashboard_screen.dart';
import 'screens/login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Sesi.i.muat();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Timer? _cobaKirim;

  @override
  void initState() {
    super.initState();
    // token kedaluwarsa / dicabut (mis. sandi diganti di web) -> balik ke halaman masuk
    Api.i.saatTidakSah = () async {
      await Sesi.i.hapus();
      navigatorKey.currentState?.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
    };
    // Selama aplikasi terbuka dan masih ada foto antre, coba kirim tiap 20 detik
    // (sinyal bisa balik kapan saja tanpa aplikasi ditutup-buka).
    _cobaKirim = Timer.periodic(const Duration(seconds: 20), (_) {
      if (Sesi.i.masuk && AntrianUnggah.jumlah.value > 0) AntrianUnggah.prosesSemua().catchError((_) => 0);
    });
  }




  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'MIKRONET',
      theme: temaMikronet(),
      home: Sesi.i.masuk ? DashboardScreen(userName: Sesi.i.pengguna!.nama, userClass: Sesi.i.pengguna!.kelas?.nama ?? '-') : const LoginScreen(),
    );
  }
}
