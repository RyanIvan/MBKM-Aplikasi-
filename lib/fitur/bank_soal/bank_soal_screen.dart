import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/rute.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../data/db_lokal.dart';
import '../../data/model/guru.dart';
import 'soal_form_screen.dart';
import 'soal_logika.dart';

const pesanTerkunci = 'Soal ini dikunci karena kuisnya sudah dikerjakan siswa, jadi tidak bisa diubah atau dihapus.';

/// Bank soal pretest/post-test per modul (0 = umum).
class BankSoalScreen extends StatefulWidget {
  const BankSoalScreen({super.key});

  @override
  State<BankSoalScreen> createState() => _BankSoalScreenState();
}

class _BankSoalScreenState extends State<BankSoalScreen> {
  int _modul = 0;
  List<Soal>? _soal;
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
    final modul = _modul;
    final kunci = 'soal_$modul';
    try {
      final j = await Api.i.get('/soal', query: {'modul': '$modul'});
      final data = (j['data'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      await DbLokal.i.simpanCache(kunci, data);
      if (!mounted || modul != _modul) return;
      setState(() {
        _soal = data.map(Soal.dariJson).toList();
        _offlineSejak = null;
        _memuat = false;
      });
    } on ApiException catch (e) {
      final c = e.offline ? await DbLokal.i.ambilCache(kunci) : null;
      if (!mounted || modul != _modul) return;
      setState(() {
        if (c != null) {
          _soal = (c.isi as List).map((x) => Soal.dariJson(Map<String, dynamic>.from(x as Map))).toList();
          _offlineSejak = c.waktu;
        } else {
          _soal = null;
          _galat = e.pesan;
        }
        _memuat = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _soal = null;
        _galat = teksGalat(e);
        _memuat = false;
      });
    }
  }

  void _pilihModul(int n) {
    if (n == _modul) return;
    setState(() {
      _modul = n;
      _soal = null;
    });
    _muat();
  }

  Future<void> _bukaForm([Soal? s]) async {
    if (s != null && s.terkunci) {
      pesan(context, pesanTerkunci, galat: true);
      return;
    }
    final simpan = await buka<bool>(context, SoalFormScreen(soal: s, modulNomor: s?.modulNomor ?? _modul));
    if (simpan == true) _muat();
  }

  Future<void> _hapus(Soal s) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus soal?'),
        content: Text('"${s.teks}"\n\nSoal yang dihapus tidak bisa dikembalikan.', maxLines: 6, overflow: TextOverflow.ellipsis),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Warna.bahaya),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    try {
      await Api.i.delete('/soal/${s.id}');
      if (!mounted) return;
      pesan(context, 'Soal dihapus.');
      _muat();
    } on ApiException catch (e) {
      if (!mounted) return;
      pesan(context, e.pesan, galat: true);
      if (e.kode == 409) _muat();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bank Soal')),
      floatingActionButton: _offlineSejak == null
          ? FloatingActionButton.extended(
              onPressed: () => _bukaForm(),
              backgroundColor: Warna.aksen,
              foregroundColor: Warna.tinta,
              icon: const Icon(Icons.add),
              label: const Text('Tambah soal'),
            )
          : null,
      body: Column(children: [
        SizedBox(
          height: 56,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            itemCount: 11,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, n) => ChoiceChip(
              label: Text(n == 0 ? 'Umum' : 'Modul $n'),
              selected: _modul == n,
              onSelected: (_) => _pilihModul(n),
            ),
          ),
        ),
        if (_offlineSejak != null) PitaOffline(waktu: _offlineSejak!),
        Expanded(child: _isi()),
      ]),
    );
  }

  Widget _isi() {
    if (_memuat && _soal == null) return const Memuat();
    if (_galat != null && _soal == null) return Gagal(pesan: _galat!, cobaLagi: _muat);
    final soal = _soal ?? const <Soal>[];
    return RefreshIndicator(
      onRefresh: _muat,
      child: soal.isEmpty
          ? ListView(children: [
              const SizedBox(height: 80),
              Kosong(ikon: Icons.quiz_outlined, teks: 'Belum ada soal untuk ${_modul == 0 ? 'materi umum' : 'Modul $_modul'}.'),
            ])
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              itemCount: soal.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) => i == 0
                  ? Text('${soal.length} soal', style: const TextStyle(color: Warna.redup))
                  : _KartuSoal(
                      soal: soal[i - 1],
                      nomor: i,
                      bisaUbah: _offlineSejak == null,
                      onUbah: () => _bukaForm(soal[i - 1]),
                      onHapus: () => _hapus(soal[i - 1]),
                    ),
            ),
    );
  }
}

class _KartuSoal extends StatelessWidget {
  final Soal soal;
  final int nomor;
  final bool bisaUbah;
  final VoidCallback onUbah;
  final VoidCallback onHapus;

  const _KartuSoal({required this.soal, required this.nomor, required this.bisaUbah, required this.onUbah, required this.onHapus});

  Widget _lencana(String teks, Color warna, {IconData? ikon}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: warna.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (ikon != null) ...[Icon(ikon, size: 12, color: warna), const SizedBox(width: 4)],
          Text(teks, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: warna)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final aktif = bisaUbah && !soal.terkunci;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: bisaUbah ? onUbah : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 6, runSpacing: 4, children: [
              _lencana('#$nomor', Warna.redup),
              _lencana(labelUntuk(soal.untuk), Warna.primer),
              if (soal.contoh) _lencana('contoh', const Color(0xFFB7791F)),
              if (soal.terkunci) _lencana('terkunci', Warna.bahaya, ikon: Icons.lock_rounded),
            ]),
            const SizedBox(height: 10),
            Text(soal.teks, style: const TextStyle(fontWeight: FontWeight.w600, color: Warna.tinta)),
            const SizedBox(height: 8),
            for (var i = 0; i < soal.opsi.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == soal.kunci ? Warna.ok : Warna.permukaan2,
                      shape: BoxShape.circle,
                    ),
                    child: Text(i < hurufOpsi.length ? hurufOpsi[i] : '?',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: i == soal.kunci ? Colors.white : Warna.redup)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      soal.opsi[i],
                      style: TextStyle(
                        color: i == soal.kunci ? Warna.ok : Warna.tinta,
                        fontWeight: i == soal.kunci ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ),
                  if (i == soal.kunci) const Icon(Icons.check_circle_rounded, size: 18, color: Warna.ok),
                ]),
              ),
            if (soal.terkunci)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(pesanTerkunci, style: TextStyle(fontSize: 12, color: Warna.redup)),
              ),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton.icon(onPressed: aktif ? onUbah : null, icon: const Icon(Icons.edit_outlined, size: 18), label: const Text('Ubah')),
              TextButton.icon(
                onPressed: aktif ? onHapus : null,
                style: TextButton.styleFrom(foregroundColor: Warna.bahaya),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Hapus'),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}
