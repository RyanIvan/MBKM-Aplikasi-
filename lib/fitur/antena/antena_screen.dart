import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../alat/widget_alat.dart';
import '../../core/rute.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../data/db_lokal.dart';
import '../alat/titik_fokus/titik_fokus_screen.dart';

/// Panduan praktikum P4: wajanbolic + link P2P. Semua dari aset, jalan offline.
class AntenaScreen extends StatefulWidget {
  const AntenaScreen({super.key});

  @override
  State<AntenaScreen> createState() => _AntenaScreenState();
}

class _AntenaScreenState extends State<AntenaScreen> {
  static const _kunciAlat = 'antena_alat'; // cache centang alat

  Map<String, dynamic>? _data;
  Set<int> _centang = {}; // indeks alat yang sudah siap
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _galat = null);
    try {
      final teks = await rootBundle.loadString('assets/konten/antena.json');
      final data = jsonDecode(teks) as Map<String, dynamic>;
      Set<int> centang = {};
      try {
        final c = await DbLokal.i.ambilCache(_kunciAlat);
        if (c?.isi is List) centang = (c!.isi as List).whereType<num>().map((e) => e.toInt()).toSet();
      } catch (_) {} // gagal baca centang, mulai kosong saja
      if (!mounted) return;
      setState(() {
        _data = data;
        _centang = centang;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _galat = 'Panduan gagal dibuka: $e');
    }
  }

  void _ubahCentang(int i, bool v) {
    setState(() {
      if (v) {
        _centang.add(i);
      } else {
        _centang.remove(i);
      }
    });
    DbLokal.i.simpanCache(_kunciAlat, _centang.toList()..sort()); // simpan tiap berubah
  }

  void _bukaTitikFokus() => buka(context, const TitikFokusScreen());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panduan Antena P2P'),
        flexibleSpace: const LatarAppBarAlat(modul: 'Modul 4'),
        actions: [IconButton(tooltip: 'Hitung titik fokus', onPressed: _bukaTitikFokus, icon: const Icon(Icons.calculate_outlined))],
      ),
      body: _isi(),
    );
  }

  Widget _isi() {
    if (_galat != null) return Gagal(pesan: _galat!, cobaLagi: _muat);
    final d = _data;
    if (d == null) return const Memuat();

    final tujuan = _teksList(d['tujuan']);
    final alat = _teksList(d['alat']);
    final teori = _petaList(d['teori']);
    final tahap = _petaList(d['tahap']);
    final tantangan = _teksList(d['tantangan']);
    final masalah = ((d['masalah'] ?? const []) as List).map(_teksList).toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        _Header(judul: '${d['judul'] ?? ''}', sub: '${d['sub'] ?? ''}', durasi: '${d['durasi'] ?? ''}'),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (tujuan.isNotEmpty)
                _Bagian(
                  judul: 'Tujuan',
                  ikon: Icons.flag_outlined,
                  anak: [for (var i = 0; i < tujuan.length; i++) _Butir(nomor: '${i + 1}.', teks: tujuan[i])],
                ),
              if (alat.isNotEmpty)
                _Bagian(
                  judul: 'Alat dan bahan (${_centang.where((i) => i < alat.length).length}/${alat.length} siap)',
                  ikon: Icons.checklist_rounded,
                  anak: [
                    for (var i = 0; i < alat.length; i++)
                      CheckboxListTile(
                        value: _centang.contains(i),
                        onChanged: (v) => _ubahCentang(i, v ?? false),
                        title: Text(alat[i], style: const TextStyle(fontSize: 14)),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                      ),
                  ],
                ),
              Card(
                color: Warna.aksen.withValues(alpha: 0.18),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Panjang feeder: F = D² / (16 × d)',
                        style: TextStyle(fontWeight: FontWeight.w800, color: Warna.tinta),
                      ),
                      const SizedBox(height: 4),
                      const Text('Ukur diameter dan kedalaman wajan, lalu hitung titik fokusnya di sini.', style: TextStyle(fontSize: 13, color: Warna.redup)),
                      const SizedBox(height: 12),
                      FilledButton.icon(onPressed: _bukaTitikFokus, icon: const Icon(Icons.calculate_outlined), label: const Text('Hitung titik fokus')),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (teori.isNotEmpty)
                _Bagian(
                  judul: 'Kamus istilah',
                  ikon: Icons.menu_book_outlined,
                  anak: [
                    for (final t in teori)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '${t['istilah']}: ',
                                style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.primer),
                              ),
                              TextSpan(text: '${t['arti']}'),
                            ],
                          ),
                          style: const TextStyle(fontSize: 14, color: Warna.tinta, height: 1.4),
                        ),
                      ),
                  ],
                ),
              if (tahap.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 8, 4, 8),
                  child: Text(
                    'Langkah praktikum',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Warna.tinta),
                  ),
                ),
                for (var i = 0; i < tahap.length; i++) ...[_KartuTahap(tahap: tahap[i], awalTerbuka: i == 0), const SizedBox(height: 8)],
                const SizedBox(height: 4),
              ],
              if (masalah.isNotEmpty)
                _Bagian(
                  judul: 'Gejala, penyebab, solusi',
                  ikon: Icons.build_circle_outlined,
                  anak: [for (final m in masalah) _KartuMasalah(baris: m)],
                ),
              if (tantangan.isNotEmpty)
                _Bagian(
                  judul: 'Tantangan',
                  ikon: Icons.emoji_events_outlined,
                  anak: [for (var i = 0; i < tantangan.length; i++) _Butir(nomor: '${i + 1}.', teks: tantangan[i])],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

List<String> _teksList(Object? x) => x is List ? x.map((e) => '$e').toList() : const [];

List<Map<String, dynamic>> _petaList(Object? x) => x is List ? x.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : const [];

class _Header extends StatelessWidget {
  final String judul, sub, durasi;

  const _Header({required this.judul, required this.sub, required this.durasi});

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(gradient: Warna.gradasiHero),
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          judul,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white, height: 1.25),
        ),
        const SizedBox(height: 8),
        if (sub.isNotEmpty) Text(sub, style: const TextStyle(color: Colors.white70, height: 1.4)),
        if (durasi.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: Warna.aksen, borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.schedule_rounded, size: 14, color: Warna.tinta),
                const SizedBox(width: 4),
                Text(
                  durasi,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Warna.tinta),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

class _Bagian extends StatelessWidget {
  final String judul;
  final IconData ikon;
  final List<Widget> anak;

  const _Bagian({required this.judul, required this.ikon, required this.anak});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(ikon, size: 20, color: Warna.primer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    judul,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Warna.tinta),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...anak,
          ],
        ),
      ),
    ),
  );
}

class _Butir extends StatelessWidget {
  final String nomor;
  final String teks;

  const _Butir({required this.nomor, required this.teks});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 22,
          child: Text(
            nomor,
            style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.primer),
          ),
        ),
        Expanded(
          child: Text(teks, style: const TextStyle(fontSize: 14, color: Warna.tinta, height: 1.4)),
        ),
      ],
    ),
  );
}

class _KartuTahap extends StatelessWidget {
  final Map<String, dynamic> tahap;
  final bool awalTerbuka;

  const _KartuTahap({required this.tahap, this.awalTerbuka = false});

  @override
  Widget build(BuildContext context) {
    final langkah = _petaList(tahap['langkah']);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: awalTerbuka,
        shape: const Border(), // hilangkan garis bawaan
        collapsedShape: const Border(),
        title: Text(
          '${tahap['judul'] ?? ''}',
          style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta),
        ),
        subtitle: Text('${langkah.length} langkah', style: const TextStyle(fontSize: 12, color: Warna.redup)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (var i = 0; i < langkah.length; i++) _Langkah(nomor: i + 1, langkah: langkah[i])],
      ),
    );
  }
}

class _Langkah extends StatelessWidget {
  final int nomor;
  final Map<String, dynamic> langkah;

  const _Langkah({required this.nomor, required this.langkah});

  @override
  Widget build(BuildContext context) {
    final gambar = _teksList(langkah['gambar']);
    final kode = langkah['kode'] as String?;
    final tabel = langkah['tabel'] is Map ? Map<String, dynamic>.from(langkah['tabel'] as Map) : null;
    final catatan = langkah['catatan'] as String?;
    final cek = _teksList(langkah['cek']);

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: Warna.primer,
                child: Text(
                  '$nomor',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    '${langkah['judul'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (langkah['isi'] != null) Text('${langkah['isi']}', style: const TextStyle(fontSize: 14, color: Warna.tinta, height: 1.45)),
          for (final g in gambar) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => _lihatGambar(context, g),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  g,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Container(
                    height: 80,
                    color: Warna.permukaan2,
                    child: const Center(child: Icon(Icons.image_not_supported_outlined, color: Warna.redup)),
                  ),
                ),
              ),
            ),
          ],
          if (kode != null && kode.isNotEmpty) ...[const SizedBox(height: 10), _BlokKode(kode: kode)],
          if (tabel != null) ...[
            const SizedBox(height: 10),
            _Tabel(kolom: _teksList(tabel['kolom']), baris: ((tabel['baris'] ?? const []) as List).map(_teksList).toList()),
          ],
          if (catatan != null && catatan.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Warna.aksen.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
                border: Border(left: BorderSide(color: Warna.aksen.withValues(alpha: 0.9), width: 4)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lightbulb_outline_rounded, size: 18, color: Warna.tinta),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(catatan, style: const TextStyle(fontSize: 13, color: Warna.tinta, height: 1.4)),
                  ),
                ],
              ),
            ),
          ],
          if (cek.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Warna.ok.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(10)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Cek sebelum lanjut',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Warna.ok),
                  ),
                  const SizedBox(height: 4),
                  for (final c in cek)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_box_outlined, size: 16, color: Warna.ok),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(c, style: const TextStyle(fontSize: 13, color: Warna.tinta)),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _lihatGambar(BuildContext context, String aset) => showDialog<void>(
    context: context,
    builder: (c) => Dialog(
      insetPadding: const EdgeInsets.all(12),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          InteractiveViewer(maxScale: 5, child: Image.asset(aset)), // bisa di-zoom
          Positioned(
            top: 4,
            right: 4,
            child: IconButton.filledTonal(onPressed: () => Navigator.pop(c), icon: const Icon(Icons.close_rounded)),
          ),
        ],
      ),
    ),
  );
}

class _BlokKode extends StatelessWidget {
  final String kode;

  const _BlokKode({required this.kode});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: Warna.tinta, borderRadius: BorderRadius.circular(10)),
    child: Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: SelectableText(
              kode,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13, color: Color(0xFFE6EDF7)),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Salin',
          onPressed: () {
            Clipboard.setData(ClipboardData(text: kode));
            pesan(context, 'Disalin: $kode');
          },
          icon: const Icon(Icons.copy_rounded, size: 18, color: Colors.white70),
        ),
      ],
    ),
  );
}

class _Tabel extends StatelessWidget {
  final List<String> kolom;
  final List<List<String>> baris;

  const _Tabel({required this.kolom, required this.baris});

  @override
  Widget build(BuildContext context) {
    TableRow barisTabel(List<String> isi, {bool kepala = false}) => TableRow(
      decoration: BoxDecoration(color: kepala ? Warna.permukaan2 : Colors.white),
      children: [
        for (var i = 0; i < kolom.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Text(
              i < isi.length ? isi[i] : '',
              style: TextStyle(fontSize: 13, fontWeight: kepala ? FontWeight.w700 : FontWeight.w400, color: Warna.tinta),
            ),
          ),
      ],
    );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal, // tabel lebar bisa digeser
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: MediaQuery.sizeOf(context).width - 64),
        child: Table(
          defaultColumnWidth: const IntrinsicColumnWidth(),
          border: TableBorder.all(color: Warna.garis, borderRadius: BorderRadius.circular(8)),
          children: [barisTabel(kolom, kepala: true), for (final b in baris) barisTabel(b)],
        ),
      ),
    );
  }
}

class _KartuMasalah extends StatelessWidget {
  final List<String> baris; // [gejala, penyebab, solusi]

  const _KartuMasalah({required this.baris});

  @override
  Widget build(BuildContext context) {
    String ambil(int i) => i < baris.length ? baris[i] : '-';
    Widget bagian(String label, String isi, Color warna) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: TextStyle(fontWeight: FontWeight.w700, color: warna),
            ),
            TextSpan(text: isi),
          ],
        ),
        style: const TextStyle(fontSize: 13, color: Warna.tinta, height: 1.4),
      ),
    );

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Warna.latar,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Warna.garis),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ambil(0),
            style: const TextStyle(fontWeight: FontWeight.w800, color: Warna.bahaya),
          ), // gejala
          bagian('Penyebab', ambil(1), Warna.redup),
          bagian('Solusi', ambil(2), Warna.ok),
        ],
      ),
    );
  }
}
