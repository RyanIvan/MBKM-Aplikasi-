import 'package:shared_preferences/shared_preferences.dart';

/// Alamat server web MIKRO-NET. Bisa diganti dengan menekan lama logo di halaman masuk,
/// misalnya ke laptop waktu demo (http://192.168.x.x:8091) atau emulator (http://10.0.2.2:8091).
class Konfig {
  static const urlBawaan = 'https://mbkm-mikronet.id';

  /// Versi yang tampil di Profil. Samakan dengan `version:` di pubspec.yaml setiap rilis.
  static const versi = '1.0.1';
  static const _kunci = 'server_url';

  static Future<String> url() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kunci) ?? urlBawaan;
  }

  static Future<void> simpanUrl(String url) async {
    final p = await SharedPreferences.getInstance();
    var u = url.trim();
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    if (u.isEmpty || u == urlBawaan) {
      await p.remove(_kunci);
    } else {
      await p.setString(_kunci, u);
    }
  }
}
