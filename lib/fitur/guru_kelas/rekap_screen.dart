import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/rute.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../data/db_lokal.dart';
import '../../data/model/guru.dart';
import 'detail_siswa_screen.dart';
import 'modul_statis.dart';

/// Rekap pengumpulan satu kelas per modul.
class RekapScreen extends StatefulWidget {
  final KelasGuru kelas;

  const RekapScreen({super.key, required this.kelas});

  @override
  State<RekapScreen> createState() => _RekapScreenState();
}

class _RekapScreenState extends State<RekapScreen> {
  ModulStatis _modul = daftarModulStatis.first;
  List<RekapSiswa>? _siswa;
  String? _galat;
  DateTime? _offlineSejak;
  bool _memuat = true;

  String get _kunciCache => 'rekap_${widget.kelas.id}_${_modul.id}';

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
    final kunci = _kunciCache;
    try {
      final j = await Api.i.get('/kelas/${widget.kelas.id}/pengumpulan', query: {'modul': '${_modul.id}'});
      final data = Map<String, dynamic>.from(j['data'] as Map);
      final daftar = (data['siswa'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      await DbLokal.i.simpanCache(kunci, daftar);
      if (!mounted || kunci != _kunciCache) return;
      setState(() {
        _siswa = daftar.map(RekapSiswa.dariJson).toList();
        _offlineSejak = null;
        _memuat = false;
      });
    } on ApiException catch (e) {
      final c = e.offline ? await DbLokal.i.ambilCache(kunci) : null;
      if (!mounted || kunci != _kunciCache) return;
      setState(() {
        if (c != null) {
          _siswa = (c.isi as List).map((x) => RekapSiswa.dariJson(Map<String, dynamic>.from(x as Map))).toList();
          _offlineSejak = c.waktu;
        } else {
          _siswa = null;
          _galat = e.pesan;
        }
        _memuat = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _siswa = null;
        _galat = teksGalat(e);
        _memuat = false;
      });
    }
  }

  void _gantiModul(ModulStatis? m) {
    if (m == null || m.id == _modul.id) return;
    setState(() {
      _modul = m;
      _siswa = null;
    });
    _muat();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Rekap ${widget.kelas.nama}')),
      body: Column(children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: DropdownButtonFormField<ModulStatis>(
            initialValue: _modul,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Modul'),
            items: [
              for (final m in daftarModulStatis)
                DropdownMenuItem(value: m, child: Text('Modul ${m.nomor} · ${m.judul}', overflow: TextOverflow.ellipsis)),
            ],
            onChanged: _gantiModul,
          ),
        ),
        if (_offlineSejak != null) PitaOffline(waktu: _offlineSejak!),
        Expanded(child: _isi()),
      ]),
    );
  }

  Widget _isi() {
    if (_memuat && _siswa == null) return const Memuat();
    if (_galat != null && _siswa == null) return Gagal(pesan: _galat!, cobaLagi: _muat);
    final siswa = _siswa ?? const <RekapSiswa>[];
    return RefreshIndicator(
      onRefresh: _muat,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Ringkasan(siswa: siswa),
          const SizedBox(height: 12),
          const _CatatanWeb(),
          const SizedBox(height: 16),
          if (siswa.isEmpty)
            const Kosong(ikon: Icons.person_off_outlined, teks: 'Belum ada siswa di kelas ini.')
          else
            for (final s in siswa) ...[
              _BarisSiswa(siswa: s, modul: _modul),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _Ringkasan extends StatelessWidget {
  final List<RekapSiswa> siswa;

  const _Ringkasan({required this.siswa});

  @override
  Widget build(BuildContext context) {
    final kumpul = siswa.where((s) => s.status == 'dikumpulkan').length;
    final draf = siswa.where((s) => s.status == 'draf').length;
    final belum = siswa.length - kumpul - draf;
    final nilai = siswa.map((s) => s.nilai).whereType<int>().toList();
    final rata = nilai.isEmpty ? '-' : (nilai.reduce((a, b) => a + b) / nilai.length).toStringAsFixed(1);

    Widget kotak(String angka, String label, Color warna) => Expanded(
          child: Column(children: [
            Text(angka, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: warna)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 12, color: Warna.redup)),
          ]),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Row(children: [
          kotak('$kumpul', 'Dikumpulkan', Warna.ok),
          kotak('$draf', 'Draf', gayaStatus('draf').warna),
          kotak('$belum', 'Belum', Warna.bahaya),
          kotak(rata, 'Rata-rata', Warna.primer),
        ]),
      ),
    );
  }
}

class _CatatanWeb extends StatelessWidget {
  const _CatatanWeb();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Warna.permukaan2, borderRadius: BorderRadius.circular(12)),
        child: const Row(children: [
          Icon(Icons.info_outline_rounded, size: 18, color: Warna.primer),
          SizedBox(width: 8),
          Expanded(
            child: Text('Di aplikasi ini kamu cuma bisa melihat. Penilaian dilakukan di web MIKRONET.',
                style: TextStyle(fontSize: 13, color: Warna.tinta)),
          ),
        ]),
      );
}

class _BarisSiswa extends StatelessWidget {
  final RekapSiswa siswa;
  final ModulStatis modul;

  const _BarisSiswa({required this.siswa, required this.modul});

  @override
  Widget build(BuildContext context) {
    final g = gayaStatus(siswa.status);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => buka(context, DetailSiswaScreen(siswa: siswa, modul: modul)),
        title: Text(siswa.nama, style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text('NIS ${siswa.nis ?? '-'}', style: const TextStyle(fontSize: 12, color: Warna.redup)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: g.warna.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
              child: Text(g.label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: g.warna)),
            ),
            Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.attach_file_rounded, size: 14, color: Warna.redup),
              Text('${siswa.berkas.length}', style: const TextStyle(fontSize: 12, color: Warna.redup)),
            ]),
          ]),
        ),
        trailing: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(siswa.nilai?.toString() ?? '-',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Warna.primer)),
          const Text('nilai', style: TextStyle(fontSize: 11, color: Warna.redup)),
        ]),
      ),
    );
  }
}
