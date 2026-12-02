import 'package:flutter/material.dart';

import '../galat_input.dart';
import '../widget_alat.dart';
import 'bandwidth_logika.dart';

class BandwidthScreen extends StatelessWidget {
  const BandwidthScreen({super.key});

  @override
  Widget build(BuildContext context) => warnaModul(
    'Modul 6',
    DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const JudulAlat(judul: 'Kalkulator Bandwidth', modul: 'Modul 6'),
          flexibleSpace: const LatarAppBarAlat(modul: 'Modul 6'),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Color(0xFFF3C54D),
            indicatorWeight: 3,
            labelStyle: TextStyle(fontWeight: FontWeight.w800),
            tabs: [
              Tab(icon: Icon(Icons.swap_vert_rounded, size: 20), text: 'Konversi'),
              Tab(icon: Icon(Icons.pie_chart_rounded, size: 20), text: 'Bagi PCQ'),
              Tab(icon: Icon(Icons.download_rounded, size: 20), text: 'Waktu unduh'),
            ],
          ),
        ),
        body: const TabBarView(children: [_TabKonversi(), _TabPcq(), _TabUnduh()]),
      ),
    ),
  );
}

// angka rapi: buang nol di belakang
String _angka(double n) {
  final s = n.toStringAsFixed(n.abs() >= 100 ? 2 : 4);
  return s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
}

const _angkaKb = TextInputType.numberWithOptions(decimal: true);

class _TabKonversi extends StatefulWidget {
  const _TabKonversi();

  @override
  State<_TabKonversi> createState() => _TabKonversiState();
}

class _TabKonversiState extends State<_TabKonversi> {
  final _nilai = TextEditingController(text: '20');
  SatuanBw _dari = SatuanBw.mbps;
  HasilKonversiBw? _hasil;
  String? _galat;

  @override
  void dispose() {
    _nilai.dispose();
    super.dispose();
  }

  void _hitung() => setState(() {
    try {
      _hasil = konversiBw(_nilai.text, _dari);
      _galat = null;
    } on GalatInput catch (e) {
      _hasil = null;
      _galat = e.pesan;
    }
  });

  @override
  Widget build(BuildContext context) {
    final h = _hasil;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Medan(_nilai, 'Nilai', keyboard: _angkaKb),
        jarak,
        SegmentedButton<SatuanBw>(
          segments: [for (final s in SatuanBw.values) ButtonSegment(value: s, label: Text(s.label))],
          selected: {_dari},
          onSelectionChanged: (s) => setState(() => _dari = s.first),
        ),
        jarak,
        TombolProses('Konversi', ikon: Icons.swap_vert_rounded, onTekan: _hitung),
        jarak,
        if (_galat != null) KotakGalat(_galat!),
        if (h != null)
          Bagian(
            judul: 'Hasil',
            children: [
              BarisNilai('kbps', _angka(h.kbps)),
              BarisNilai('Mbps', _angka(h.mbps)),
              BarisNilai('MB/s', _angka(h.mbs)),
              jarak,
              const KotakInfo('b kecil = bit, B besar = byte. 1 byte = 8 bit, jadi 8 Mbps ≈ 1 MB/s.'),
            ],
          ),
      ],
    );
  }
}

class _TabPcq extends StatefulWidget {
  const _TabPcq();

  @override
  State<_TabPcq> createState() => _TabPcqState();
}

class _TabPcqState extends State<_TabPcq> {
  final _total = TextEditingController(text: '50');
  final _klien = TextEditingController(text: '10');
  final _lan = TextEditingController(text: '192.168.10.0/24');
  HasilPcq? _hasil;
  String? _galat;

  @override
  void dispose() {
    for (final c in [_total, _klien, _lan]) {
      c.dispose();
    }
    super.dispose();
  }

  void _hitung() => setState(() {
    try {
      _hasil = bagiPcq(_total.text, _klien.text, target: _lan.text);
      _galat = null;
    } on GalatInput catch (e) {
      _hasil = null;
      _galat = e.pesan;
    }
  });

  @override
  Widget build(BuildContext context) {
    final h = _hasil;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(child: Medan(_total, 'Total bandwidth (Mbps)', keyboard: _angkaKb)),
            const SizedBox(width: 8),
            Expanded(child: Medan(_klien, 'Klien aktif', keyboard: TextInputType.number)),
          ],
        ),
        jarak,
        Medan(_lan, 'Jaringan LAN (target)', petunjuk: '192.168.10.0/24'),
        jarak,
        TombolProses('Bagi rata', ikon: Icons.call_split_rounded, onTekan: _hitung),
        jarak,
        if (_galat != null) KotakGalat(_galat!),
        if (h != null) ...[
          Bagian(
            judul: 'Jatah per klien',
            children: [BarisNilai('Per klien', '${_angka(h.jatahMbps)} Mbps'), BarisNilai('Saran pcq-rate', h.pcqRate, mono: true)],
          ),
          jarak,
          BlokKode(h.skrip, judul: 'Skrip RouterOS'),
          jarak,
          const KotakInfo(
            'pcq-rate = batas atas tiap klien. Kalau diisi 0, jatah dibagi otomatis '
            'sesuai jumlah klien yang lagi aktif.',
          ),
        ],
      ],
    );
  }
}

class _TabUnduh extends StatefulWidget {
  const _TabUnduh();

  @override
  State<_TabUnduh> createState() => _TabUnduhState();
}

class _TabUnduhState extends State<_TabUnduh> {
  final _ukuran = TextEditingController(text: '4');
  final _kecepatan = TextEditingController(text: '20');
  SatuanBerkas _satuan = SatuanBerkas.gb;
  HasilUnduh? _hasil;
  String? _galat;

  @override
  void dispose() {
    _ukuran.dispose();
    _kecepatan.dispose();
    super.dispose();
  }

  void _hitung() => setState(() {
    try {
      _hasil = estimasiUnduh(_ukuran.text, _satuan, _kecepatan.text);
      _galat = null;
    } on GalatInput catch (e) {
      _hasil = null;
      _galat = e.pesan;
    }
  });

  @override
  Widget build(BuildContext context) {
    final h = _hasil;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(child: Medan(_ukuran, 'Ukuran berkas', keyboard: _angkaKb)),
            const SizedBox(width: 8),
            SegmentedButton<SatuanBerkas>(
              segments: [for (final s in SatuanBerkas.values) ButtonSegment(value: s, label: Text(s.label))],
              selected: {_satuan},
              onSelectionChanged: (s) => setState(() => _satuan = s.first),
            ),
          ],
        ),
        jarak,
        Medan(_kecepatan, 'Kecepatan internet (Mbps)', keyboard: _angkaKb),
        jarak,
        TombolProses('Hitung waktu', ikon: Icons.timer_outlined, onTekan: _hitung),
        jarak,
        if (_galat != null) KotakGalat(_galat!),
        if (h != null)
          Bagian(
            judul: 'Perkiraan waktu unduh',
            children: [
              Text(
                h.teks,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, fontFamily: 'monospace'),
              ),
              const Text('jam : menit : detik', textAlign: TextAlign.center),
              jarak,
              BarisNilai('Kecepatan efektif (90%)', '${_angka(h.kecepatanEfektif)} Mbps'),
              jarak,
              const KotakInfo('Efisiensi 90% karena sebagian bandwidth terpakai untuk header paket. 1 GB dihitung 1024 MB.'),
            ],
          ),
      ],
    );
  }
}
