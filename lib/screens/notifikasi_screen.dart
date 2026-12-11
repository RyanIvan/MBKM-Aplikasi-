import 'package:flutter/material.dart';

import '../core/animasi.dart';
import '../core/api_client.dart';
import '../core/rute.dart';
import '../core/tema.dart';
import '../core/ui.dart';
import '../data/model/diskusi.dart';

/// Kotak masuk notifikasi (ikon lonceng). Data dari GET /api/v1/notifikasi.
class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  late Future<List<Notifikasi>> _muat = _ambil();

  Future<List<Notifikasi>> _ambil() async {
    final j = await Api.i.get('/notifikasi');
    return (j['data'] as List).map((e) => Notifikasi.dariJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  IconData _ikon(String jenis) => switch (jenis) {
    'balasan' => Icons.forum_rounded,
    'modul' => Icons.menu_book_rounded,
    'tugas' => Icons.assignment_rounded,
    'nilai' => Icons.grade_rounded,
    _ => Icons.notifications_rounded,
  };

  Future<void> _ketuk(Notifikasi n) async {
    if (!n.dibaca) {
      Api.i.patch('/notifikasi/${n.id}').catchError((_) => <String, dynamic>{});
    }
    if (n.tautanJenis != null && n.tautanId != null) {
      bukaTautan(n.tautanJenis!, n.tautanId!);
    }
    setState(() => _muat = _ambil());
  }

  Future<void> _bacaSemua() async {
    try {
      await Api.i.post('/notifikasi/baca');
      setState(() => _muat = _ambil());
    } catch (e) {
      if (mounted) pesan(context, teksGalat(e), galat: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [IconButton(tooltip: 'Tandai semua dibaca', onPressed: _bacaSemua, icon: const Icon(Icons.done_all_rounded))],
      ),
      body: FutureBuilder<List<Notifikasi>>(
        future: _muat,
        builder: (context, s) {
          if (s.connectionState != ConnectionState.done) return const Memuat();
          if (s.hasError) return Gagal(pesan: teksGalat(s.error!), cobaLagi: () => setState(() => _muat = _ambil()));
          final daftar = s.data!;
          if (daftar.isEmpty) return const Kosong(ikon: Icons.notifications_none_rounded, teks: 'Belum ada notifikasi.');
          return RefreshIndicator(
            onRefresh: () async => setState(() => _muat = _ambil()),
            child: ListView.separated(
              itemCount: daftar.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final n = daftar[i];
                return Muncul(
                  urutan: i,
                  geser: 16,
                  child: ListTile(
                    tileColor: n.dibaca ? null : Warna.permukaan2,
                    leading: CircleAvatar(backgroundColor: Warna.primer, foregroundColor: Colors.white, child: Icon(_ikon(n.jenis), size: 20)),
                    title: Text(n.judul, style: TextStyle(fontWeight: n.dibaca ? FontWeight.w500 : FontWeight.w700)),
                    subtitle: Text('${n.isi}\n${tanggalPendek(n.dibuatPada)}', maxLines: 3, overflow: TextOverflow.ellipsis),
                    isThreeLine: true,
                    onTap: () => _ketuk(n),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
