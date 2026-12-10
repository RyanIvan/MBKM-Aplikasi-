import 'package:flutter/material.dart';

import '../fitur/diskusi/topik_screen.dart';
import '../fitur/modul/modul_detail_screen.dart';

/// Kunci navigator global: dipakai notifikasi (yang datang di luar widget) untuk membuka halaman.
final navigatorKey = GlobalKey<NavigatorState>();

Future<T?> buka<T>(BuildContext context, Widget halaman) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => halaman));

/// Buka halaman tujuan notifikasi: "diskusi" -> topik, "modul" -> detail modul.
void bukaTautan(String jenis, int id) {
  final nav = navigatorKey.currentState;
  if (nav == null) return;
  final Widget? tujuan = switch (jenis) {
    'diskusi' => TopikScreen(topikId: id),
    'modul' => ModulDetailScreen(modulId: id),
    _ => null,
  };
  if (tujuan != null) {
    nav.push(MaterialPageRoute(builder: (_) => tujuan));
  }
}
