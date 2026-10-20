import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/model/pengguna.dart';

/// Token + profil pengguna yang sedang masuk. Disimpan di shared_preferences
/// supaya aplikasi tidak minta login lagi tiap dibuka (token berlaku 30 hari).
class Sesi {
  Sesi._();
  static final Sesi i = Sesi._();

  String? token;
  Pengguna? pengguna;

  bool get masuk => token != null && pengguna != null;
  bool get guru => pengguna?.peran == 'guru' || pengguna?.peran == 'admin';

  Future<void> muat() async {
    final p = await SharedPreferences.getInstance();
    token = p.getString('token');
    final j = p.getString('pengguna');
    pengguna = j == null ? null : Pengguna.dariJson(jsonDecode(j) as Map<String, dynamic>);
  }

  Future<void> simpan(String tokenBaru, Pengguna u) async {
    token = tokenBaru;
    pengguna = u;
    final p = await SharedPreferences.getInstance();
    await p.setString('token', tokenBaru);
    await p.setString('pengguna', jsonEncode(u.keJson()));
  }

  Future<void> perbaruiPengguna(Pengguna u) async {
    pengguna = u;
    final p = await SharedPreferences.getInstance();
    await p.setString('pengguna', jsonEncode(u.keJson()));
  }

  Future<void> hapus() async {
    token = null;
    pengguna = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    await p.remove('pengguna');
    await p.remove('notif_terakhir');
  }
}
