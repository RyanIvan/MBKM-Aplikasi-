import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/animasi.dart';
import '../../core/api_client.dart';
import '../../core/rute.dart';
import '../../core/sesi.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../data/db_lokal.dart';
import '../../data/model/guru.dart';
import '../../screens/notifikasi_screen.dart';
import 'rekap_screen.dart';

/// Tab pertama guru: daftar kelas yang diajar.
class KelasScreen extends StatefulWidget {
  const KelasScreen({super.key});

  @override
  State<KelasScreen> createState() => _KelasScreenState();
}

class _KelasScreenState extends State<KelasScreen> {
  static const _kunciCache = 'kelas_guru';

  List<KelasGuru>? _kelas;
  String? _galat;
  DateTime? _offlineSejak;
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _galat = null;
    });
    try {
      final j = await Api.i.get('/kelas');
      final data = (j['data'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      await DbLokal.i.simpanCache(_kunciCache, data);
      if (!mounted) return;
      setState(() {
        _kelas = data.map(KelasGuru.dariJson).toList();
        _offlineSejak = null;
        _memuat = false;
      });
    } on ApiException catch (e) {
      // offline: pakai salinan terakhir kalau ada
      final c = e.offline ? await DbLokal.i.ambilCache(_kunciCache) : null;
      if (!mounted) return;
      setState(() {
        if (c != null) {
          _kelas = (c.isi as List).map((x) => KelasGuru.dariJson(Map<String, dynamic>.from(x as Map))).toList();
          _offlineSejak = c.waktu;
        } else {
          _galat = e.pesan;
        }
        _memuat = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _galat = teksGalat(e);
        _memuat = false;
      });
    }
  }

  String get _sapaan {
    final nama = Sesi.i.pengguna?.nama.trim() ?? '';
    final depan = nama.isEmpty ? 'Guru' : nama.split(RegExp(r'\s+')).first;
    final jam = DateTime.now().hour;
    final waktu = jam < 11 ? 'Selamat pagi' : (jam < 15 ? 'Selamat siang' : (jam < 18 ? 'Selamat sore' : 'Selamat malam'));
    return '$waktu, $depan';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_sapaan),
            const Text(
              'Kelas yang kamu ajar',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: Colors.white70),
            ),
          ],
        ),
        actions: [IconButton(tooltip: 'Notifikasi', icon: const Icon(Icons.notifications_outlined), onPressed: () => buka(context, const NotifikasiScreen()))],
      ),
      body: _isi(),
    );
  }

  Widget _isi() {
    if (_memuat && _kelas == null) return const Memuat();
    if (_galat != null && _kelas == null) return Gagal(pesan: _galat!, cobaLagi: _muat);
    final kelas = _kelas ?? const <KelasGuru>[];
    return Column(
      children: [
        if (_offlineSejak != null) PitaOffline(waktu: _offlineSejak!),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _muat,
            child: kelas.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 80),
                      Kosong(ikon: Icons.groups_outlined, teks: 'Belum ada kelas.\nBuat kelas lewat web MIKRONET dulu.'),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: kelas.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => Muncul(
                      urutan: i,
                      child: TekanMengecil(child: _KartuKelas(kelas: kelas[i])),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _KartuKelas extends StatelessWidget {
  final KelasGuru kelas;

  const _KartuKelas({required this.kelas});

  void _salinKode(BuildContext context) {
    Clipboard.setData(ClipboardData(text: kelas.kode!));
    pesan(context, 'Kode kelas ${kelas.kode} disalin.');
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => buka(context, RekapScreen(kelas: kelas)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Warna.permukaan2,
                child: const Icon(Icons.groups_rounded, color: Warna.primer),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            kelas.nama,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Warna.tinta),
                          ),
                        ),
                        if (!kelas.aktif) ...[const SizedBox(width: 6), const Text('(nonaktif)', style: TextStyle(fontSize: 12, color: Warna.redup))],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('${kelas.jumlahSiswa} siswa', style: const TextStyle(color: Warna.redup)),
                    if (kelas.guru != null && kelas.guru!.isNotEmpty) Text('Guru: ${kelas.guru}', style: const TextStyle(fontSize: 12, color: Warna.redup)),
                    if (kelas.kode != null && kelas.kode!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => _salinKode(context),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: Warna.permukaan2, borderRadius: BorderRadius.circular(8)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Kode: ${kelas.kode}',
                                style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700, color: Warna.primer),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.copy_rounded, size: 14, color: Warna.primer),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Warna.redup),
            ],
          ),
        ),
      ),
    );
  }
}
