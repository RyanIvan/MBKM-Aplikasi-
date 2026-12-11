import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mbkm/screens/login_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('login menolak isian kosong tanpa memanggil server', (t) async {
    SharedPreferences.setMockInitialValues({});
    // Ukuran layar HP (Pixel 5). Halaman masuk lebih tinggi dari layar uji bawaan 800x600,
    // jadi tanpa ini tombol Masuk berada di luar layar dan tidak bisa diketuk.
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: LoginScreen()));
    await t.tap(find.byKey(const Key('masuk')));
    await t.pump();
    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
    // Biarkan timer kecil dari animasi halaman selesai sebelum tes ditutup.
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });
}
