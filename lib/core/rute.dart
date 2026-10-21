import 'package:flutter/material.dart';


/// Kunci navigator global: dipakai notifikasi (yang datang di luar widget) untuk membuka halaman.
final navigatorKey = GlobalKey<NavigatorState>();

Future<T?> buka<T>(BuildContext context, Widget halaman) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => halaman));

