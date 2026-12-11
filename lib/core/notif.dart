import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../data/model/diskusi.dart';
import '../fitur/unggah/antrian_unggah.dart';
import 'api_client.dart';
import 'rute.dart';
import 'sesi.dart';

/// Notifikasi HP tanpa Firebase: aplikasi menanyakan GET /api/v1/notifikasi?sejak=(id terakhir)
/// - tiap ±15 menit di latar belakang (WorkManager Android, batas minimal 15 menit)
/// - setiap aplikasi dibuka / kembali ke depan
/// Notifikasinya sendiri dibuat server saat ada balasan diskusi, modul terbit, LKPD dibuka, atau nilai keluar.
class Notif {
  Notif._();

  static const _tugasLatar = 'cek-notifikasi';
  static const _kunciTerakhir = 'notif_terakhir';
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _siap = false;

  /// Dipanggil saat notifikasi diketuk: payload "diskusi:12" atau "modul:3".
  static void Function(String jenis, int id)? saatDiketuk;

  static const _saluran = AndroidNotificationDetails(
    'mikronet_umum',
    'Kabar MIKRONET',
    channelDescription: 'Balasan diskusi, modul baru, tugas dibuka, dan nilai',
    importance: Importance.high,
    priority: Priority.high,
    icon: '@drawable/ic_notif',
    color: Color(0xFF1E4483),
  );

  static Future<void> siapkan() async {
    if (_siap) return;
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@drawable/ic_notif')),
      onDidReceiveNotificationResponse: (r) => _olahPayload(r.payload),
    );
    _siap = true;
  }

  static void _olahPayload(String? payload) {
    if (payload == null || !payload.contains(':')) return;
    final bagian = payload.split(':');
    final id = int.tryParse(bagian[1]);
    if (id != null) saatDiketuk?.call(bagian[0], id);
  }

  /// Notifikasi yang membuka aplikasi dari keadaan tertutup.
  static Future<void> cekPembuka() async {
    final d = await _plugin.getNotificationAppLaunchDetails();
    if (d?.didNotificationLaunchApp ?? false) {
      _olahPayload(d!.notificationResponse?.payload);
    }
  }

  static Future<void> mintaIzin() async {
    await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
  }

  /// Daftarkan pengecekan berkala di latar belakang.
  static Future<void> mulaiLatar() async {
    await Workmanager().initialize(_panggilLatar);
    await Workmanager().registerPeriodicTask(
      _tugasLatar,
      _tugasLatar,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  }

  static Future<void> hentikanLatar() async {
    await Workmanager().cancelByUniqueName(_tugasLatar);
  }

  /// Ambil notifikasi baru dari server lalu tampilkan. Mengembalikan jumlah yang ditampilkan.
  static Future<int> cekSekarang() async {
    if (!Sesi.i.masuk) return 0;
    await siapkan();
    final pref = await SharedPreferences.getInstance();
    final terakhir = pref.getInt(_kunciTerakhir);
    final j = await Api.i.get('/notifikasi', query: {'sejak': '${terakhir ?? 0}'});
    final daftar = (j['data'] as List).map((e) => Notifikasi.dariJson(Map<String, dynamic>.from(e as Map))).toList();
    if (daftar.isEmpty) {
      // Belum punya notifikasi sama sekali: patokannya 0, jadi notifikasi pertama nanti tetap muncul.
      if (terakhir == null) await pref.setInt(_kunciTerakhir, 0);
      return 0;
    }
    await pref.setInt(_kunciTerakhir, daftar.map((n) => n.id).reduce((a, b) => a > b ? a : b));
    diskusiBerubah.value++;
    // Pertama kali login: jangan banjiri HP dengan notifikasi lama, cukup catat id terakhirnya.
    if (terakhir == null) return 0;
    var tampil = 0;
    for (final n in daftar.reversed.where((n) => !n.dibaca).take(5)) {
      await _plugin.show(
        id: n.id,
        title: n.judul,
        body: n.isi,
        notificationDetails: const NotificationDetails(android: _saluran),
        payload: n.tautanJenis == null ? null : '${n.tautanJenis}:${n.tautanId}',
      );
      tampil++;
    }
    return tampil;
  }
}

@pragma('vm:entry-point')
void _panggilLatar() {
  Workmanager().executeTask((tugas, data) async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      await Sesi.i.muat();
      await Notif.cekSekarang();
    } catch (_) {
      // Gagal (mis. offline) tidak apa-apa, dicoba lagi 15 menit kemudian.
    }
    try {
      // foto pengumpulan yang masih antre ikut dikirim walau aplikasi tidak dibuka
      await AntrianUnggah.prosesSemua();
    } catch (_) {
      // Gagal (mis. offline) tidak apa-apa, dicoba lagi 15 menit kemudian.
    }
    return true;
  });
}
