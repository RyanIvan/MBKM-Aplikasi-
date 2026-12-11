import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/konfig.dart';
import '../../core/notif.dart';
import '../../core/rute.dart';
import '../../core/sesi.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../data/db_lokal.dart';
import '../../data/model/pengguna.dart';
import '../../screens/login_screen.dart';
import '../unggah/antrian_unggah.dart';
import '../web/halaman_web_screen.dart';

/// Tab "Profil": data akun, info aplikasi, antrian berkas offline, dan tombol keluar.
class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  Pengguna? _pengguna = Sesi.i.pengguna;
  String _server = '';
  bool _memuat = false;
  Object? _galat;
  bool _mengirimAntrian = false;

  @override
  void initState() {
    super.initState();
    _muat();
    Konfig.url().then((u) {
      if (mounted) setState(() => _server = u);
    });
    AntrianUnggah.perbaruiJumlah();
  }

  // Mengambil profil terbaru dari GET /saya lalu menyimpannya ke sesi.
  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final j = await Api.i.get('/saya');
      final u = Pengguna.dariJson(Map<String, dynamic>.from(j['data'] as Map));
      await Sesi.i.perbaruiPengguna(u);
      if (mounted) setState(() => _pengguna = u);
    } catch (e) {
      // offline tetap tampil pakai data sesi yang tersimpan
      if (mounted) setState(() => _galat = e);
    } finally {
      if (mounted) setState(() => _memuat = false);
    }
  }

  // Mengirim semua berkas di antrian sekarang juga.
  Future<void> _kirimAntrian() async {
    setState(() => _mengirimAntrian = true);
    AntrianUnggah.pesanGagal.value = null;
    final n = await AntrianUnggah.prosesSemua();
    if (!mounted) return;
    setState(() => _mengirimAntrian = false);
    final sisa = AntrianUnggah.jumlah.value;
    final gagal = AntrianUnggah.pesanGagal.value;
    if (gagal != null) {
      pesan(context, 'Ditolak server: $gagal', galat: true);
    } else if (sisa > 0) {
      pesan(context, n > 0 ? '$n berkas terkirim, $sisa masih menunggu sinyal.' : 'Belum bisa terkirim. Cek sinyal internetmu.', galat: n == 0);
    } else {
      pesan(context, n > 0 ? '$n berkas terkirim' : 'Antrian sudah kosong');
    }
  }

  // Menampilkan dialog ya/tidak dan mengembalikan pilihan pengguna.
  Future<bool> _yakin(String judul, String isi, String tombol) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(judul),
        content: Text(isi),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tombol)),
        ],
      ),
    );
    return r == true;
  }

  // Menghapus cache modul/diskusi yang disimpan untuk mode offline.
  Future<void> _hapusOffline() async {
    if (!await _yakin('Hapus data offline?', 'Data modul, diskusi, dan draf isian yang tersimpan di HP akan dihapus. PDF unduhan dan berkas antrian tidak ikut terhapus.', 'Hapus')) return;
    await DbLokal.i.bersihkanCache();
    if (mounted) pesan(context, 'Data offline sudah dihapus');
  }

  // Keluar akun: cabut token di server, hentikan notifikasi latar, hapus sesi, lalu kembali ke halaman masuk.
  Future<void> _keluar() async {
    final antri = AntrianUnggah.jumlah.value;
    final isi = antri > 0
        ? 'Masih ada $antri berkas yang belum terkirim dan akan dihapus dari HP ini. Tetap keluar?'
        : 'Kamu perlu masuk lagi untuk memakai aplikasi.';
    if (!await _yakin('Keluar dari akun?', isi, 'Keluar')) return;

    try {
      await Api.i.delete('/token');
    } catch (_) {}
    try {
      await Notif.hentikanLatar();
    } catch (_) {}
    await AntrianUnggah.kosongkan(); // biar berkas tidak terkirim atas nama akun lain
    await Sesi.i.hapus();
    await HalamanWebScreen.lupakanSesi(); // sesi web di WebView ikut dihapus
    navigatorKey.currentState!.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final u = _pengguna;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: u == null
          ? (_memuat ? const Memuat() : Gagal(pesan: _galat == null ? 'Profil belum dimuat.' : teksGalat(_galat!), cobaLagi: _muat))
          : RefreshIndicator(
              onRefresh: _muat,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  _kepala(u),
                  if (_galat is ApiException && (_galat as ApiException).offline)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
                      child: Text('Sedang offline, data profil dari penyimpanan HP.', style: TextStyle(fontSize: 12, color: Warna.redup)),
                    ),
                  _bagian('Akun', [
                    _baris(Icons.badge_outlined, 'Peran', _namaPeran(u.peran)),
                    if (u.nis != null) _baris(Icons.numbers_rounded, 'NIS', u.nis!),
                    if (u.peran == 'siswa') _baris(Icons.class_outlined, 'Kelas', u.kelas?.nama ?? 'Belum masuk kelas'),
                    _baris(Icons.mail_outline_rounded, 'Email', u.email),
                  ]),
                  _bagian('Aplikasi', [
                    _baris(Icons.dns_outlined, 'Alamat server', _server),
                    _baris(Icons.info_outline_rounded, 'Versi aplikasi', Konfig.versi),
                  ]),
                  _bagian('Berkas offline', [_kartuAntrian()]),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      OutlinedButton.icon(
                        onPressed: _hapusOffline,
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                        icon: const Icon(Icons.cleaning_services_outlined),
                        label: const Text('Hapus data offline'),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: _keluar,
                        style: FilledButton.styleFrom(backgroundColor: Warna.bahaya),
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text('Keluar'),
                      ),
                    ]),
                  ),
                ],
              ),
            ),
    );
  }

  // Mengubah kode peran dari server menjadi teks yang enak dibaca.
  String _namaPeran(String peran) => switch (peran) {
        'siswa' => 'Siswa',
        'guru' => 'Guru',
        'admin' => 'Admin',
        _ => peran,
      };

  // Bagian atas berisi avatar inisial, nama, email, dan peran.
  Widget _kepala(Pengguna u) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      decoration: const BoxDecoration(gradient: Warna.gradasiHero),
      child: Column(children: [
        CircleAvatar(
          radius: 44,
          backgroundColor: Warna.aksen,
          child: Text(u.inisial, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Warna.hero)),
        ),
        const SizedBox(height: 12),
        Text(u.nama, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
        const SizedBox(height: 2),
        Text(u.email, style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
          child: Text(
            [_namaPeran(u.peran), if (u.kelas != null) u.kelas!.nama].join(' · '),
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
          ),
        ),
      ]),
    );
  }

  // Satu kelompok info berjudul dalam sebuah kartu.
  Widget _bagian(String judul, List<Widget> isi) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(judul, style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.redup, fontSize: 13)),
        const SizedBox(height: 8),
        Card(child: Column(children: isi)),
      ]),
    );
  }

  // Satu baris info berikon.
  Widget _baris(IconData ikon, String label, String nilai) => ListTile(
        leading: Icon(ikon, color: Warna.primer),
        title: Text(label, style: const TextStyle(fontSize: 12, color: Warna.redup)),
        subtitle: Text(nilai.isEmpty ? '-' : nilai, style: const TextStyle(fontSize: 15, color: Warna.tinta, fontWeight: FontWeight.w600)),
      );

  // Jumlah berkas yang masih antre beserta tombol kirim sekarang.
  Widget _kartuAntrian() {
    return ValueListenableBuilder<int>(
      valueListenable: AntrianUnggah.jumlah,
      builder: (_, n, _) => Column(children: [
        ListTile(
          leading: Badge(
            isLabelVisible: n > 0,
            label: Text('$n'),
            child: const Icon(Icons.cloud_upload_outlined, color: Warna.primer),
          ),
          title: Text(n == 0 ? 'Semua berkas sudah terkirim' : '$n berkas menunggu sinyal'),
          subtitle: const Text('Berkas pengumpulan yang gagal terkirim dikirim ulang otomatis.', style: TextStyle(fontSize: 12)),
          trailing: n == 0
              ? null
              : _mengirimAntrian
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : TextButton(onPressed: _kirimAntrian, child: const Text('Kirim sekarang')),
        ),
        ValueListenableBuilder<String?>(
          valueListenable: AntrianUnggah.pesanGagal,
          builder: (_, g, _) => g == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text('Terakhir ditolak server: $g', style: const TextStyle(fontSize: 12, color: Warna.bahaya)),
                ),
        ),
      ]),
    );
  }
}
