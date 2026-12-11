import 'package:flutter/material.dart';

import '../../core/animasi.dart';
import '../../core/rute.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../data/model/modul.dart';
import '../beranda/modul_layanan.dart';
import '../beranda/sampul_modul.dart';
import '../diskusi/diskusi_screen.dart';
import '../pengumpulan/pengumpulan_screen.dart';
import '../praktikum/praktikum_screen.dart';
import '../web/halaman_web_screen.dart';
import 'pdf_screen.dart';
import 'unduhan_layanan.dart';

/// Detail satu modul: tujuan pembelajaran dan enam langkah belajar.
/// Data dari GET /modul/{id}, ikut dicache supaya bisa dibuka offline.
class ModulDetailScreen extends StatefulWidget {
  const ModulDetailScreen({super.key, required this.modulId});

  final int modulId;

  @override
  State<ModulDetailScreen> createState() => _ModulDetailScreenState();
}

class _ModulDetailScreenState extends State<ModulDetailScreen> {
  final _layanan = const ModulLayanan();

  Modul? _modul;
  DateTime? _waktuCache;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final h = await _layanan.detail(widget.modulId);
      if (!mounted) return;
      setState(() {
        _modul = h.data;
        _waktuCache = h.waktuCache;
        _galat = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (_modul != null) {
        pesan(context, teksGalat(e), galat: true);
      } else {
        setState(() => _galat = teksGalat(e));
      }
    }
  }

  /// Ketuk langkah: materi/praktikum/pengumpulan punya tampilan sendiri,
  /// simulasi/LKPD/refleksi dibuka sebagai halaman web (sudah login) di dalam aplikasi.
  Future<void> _ketukLangkah(Modul m, Langkah l) async {
    if (l.status == 'terkunci') {
      pesan(context, 'Selesaikan langkah sebelumnya dulu.');
      return;
    }
    if (l.status == 'segera') {
      pesan(context, 'Langkah ini belum dibuka. Tunggu info dari gurumu ya.');
      return;
    }
    switch (l.kunci) {
      case 'materi':
        await showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          isScrollControlled: true,
          builder: (_) => _PilihanMateri(modul: m),
        );
      case 'simulasi' || 'lembar' || 'refleksi':
        await buka(context, HalamanWebScreen(judul: '${l.judul} · Modul ${m.nomor}', alamat: '/modul/${m.id}/${l.kunci}'));
      case 'praktikum':
        await buka(context, PraktikumScreen(modulId: m.id, judulModul: m.judul));
      case 'lkpd':
        await buka(context, PengumpulanScreen(modulId: m.id, judulModul: m.judul));
    }
    // status langkah bisa berubah setelah balik
    _muat();
  }

  @override
  Widget build(BuildContext context) {
    final m = _modul;
    return Scaffold(
      appBar: AppBar(title: Text(m == null ? 'Modul' : 'Modul ${m.nomor}')),
      body: m == null
          ? (_galat == null
                ? const Memuat()
                : Gagal(
                    pesan: _galat!,
                    cobaLagi: () {
                      setState(() => _galat = null);
                      _muat();
                    },
                  ))
          : RefreshIndicator(onRefresh: _muat, child: _isi(m)),
    );
  }

  Widget _isi(Modul m) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (_waktuCache != null) PitaOffline(waktu: _waktuCache!),
        SizedBox(height: 170, child: SampulModul(nomor: m.nomor, besar: true)),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [GayaSampul.untuk(m.nomor).a, Warna.hero], begin: Alignment.topCenter, end: Alignment.bottomCenter),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                m.judul,
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
              ),
              if ((m.ringkasan ?? '').isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(m.ringkasan!, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4)),
              ],
              if (m.persen != null) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ProgresBergerak(nilai: m.persen! / 100, warna: Warna.aksen, latar: Colors.white24),
                    ),
                    const SizedBox(width: 10),
                    AngkaNaik(
                      m.persen!,
                      akhiran: '%',
                      gaya: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (m.tujuan.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tujuan pembelajaran',
                      style: TextStyle(fontWeight: FontWeight.bold, color: Warna.tinta),
                    ),
                    const SizedBox(height: 8),
                    for (final t in m.tujuan)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(Icons.flag_rounded, size: 16, color: Warna.primer),
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(t, style: const TextStyle(fontSize: 13, height: 1.4))),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Text(
            'Langkah belajar',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Warna.tinta),
          ),
        ),
        if (m.langkah.isEmpty)
          const Kosong(ikon: Icons.list_alt_rounded, teks: 'Langkah belajar belum tersedia.')
        else
          for (var i = 0; i < m.langkah.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Muncul(
                urutan: i,
                child: _KartuLangkah(no: i + 1, langkah: m.langkah[i], terakhir: i == m.langkah.length - 1, onTap: () => _ketukLangkah(m, m.langkah[i])),
              ),
            ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: OutlinedButton.icon(
            onPressed: () => buka(context, DiskusiScreen(modulId: m.id, judul: 'Diskusi Modul ${m.nomor}')),
            icon: const Icon(Icons.forum_outlined),
            label: const Text('Diskusi modul ini'),
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
          ),
        ),
      ],
    );
  }
}

/// Ikon + warna + label untuk tiap status langkah.
({IconData ikon, Color warna, String label}) _gayaStatus(String status) => switch (status) {
  'selesai' => (ikon: Icons.check_circle_rounded, warna: Warna.ok, label: 'Selesai'),
  'berjalan' => (ikon: Icons.timelapse_rounded, warna: Warna.primer, label: 'Sedang dikerjakan'),
  'segera' => (ikon: Icons.schedule_rounded, warna: Warna.redup, label: 'Segera'),
  'terkunci' => (ikon: Icons.lock_rounded, warna: Warna.redup, label: 'Terkunci'),
  _ => (ikon: Icons.radio_button_unchecked_rounded, warna: Warna.redup, label: 'Belum'),
};

class _KartuLangkah extends StatelessWidget {
  const _KartuLangkah({required this.no, required this.langkah, required this.terakhir, required this.onTap});

  final int no;
  final Langkah langkah;
  final bool terakhir;
  final VoidCallback onTap;

  // ikon dan warna khas tiap langkah
  static const _ikon = <String, (IconData, Color)>{
    'materi': (Icons.menu_book_rounded, Color(0xFF3F8BDB)),
    'simulasi': (Icons.sports_esports_rounded, Color(0xFF8C62D4)),
    'praktikum': (Icons.build_rounded, Color(0xFFD9962A)),
    'lkpd': (Icons.cloud_upload_rounded, Color(0xFF26A39C)),
    'lembar': (Icons.assignment_rounded, Color(0xFFB9548F)),
    'refleksi': (Icons.lightbulb_rounded, Color(0xFF39A86A)),
  };

  @override
  Widget build(BuildContext context) {
    final g = _gayaStatus(langkah.status);
    final kunci = langkah.status == 'terkunci' || langkah.status == 'segera';
    final selesai = langkah.status == 'selesai';
    final (ikon, warna) = _ikon[langkah.kunci] ?? (Icons.circle, Warna.primer);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // garis linimasa + bulatan ikon langkah
          SizedBox(
            width: 52,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                if (!terakhir)
                  Positioned(
                    top: 44,
                    bottom: 0,
                    child: Container(
                      width: 3,
                      decoration: BoxDecoration(color: selesai ? Warna.ok.withValues(alpha: 0.5) : Warna.garis, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                Container(
                  width: 44,
                  height: 44,
                  margin: const EdgeInsets.only(top: 2),
                  decoration: BoxDecoration(
                    gradient: kunci
                        ? null
                        : LinearGradient(colors: [warna, Color.lerp(warna, Colors.black, 0.25)!], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    color: kunci ? Warna.garis : null,
                    shape: BoxShape.circle,
                    boxShadow: kunci ? null : [BoxShadow(color: warna.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Icon(ikon, color: Colors.white, size: 22),
                ),
                if (selesai)
                  Positioned(
                    top: 30,
                    right: 2,
                    child: Container(
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                      child: const Icon(Icons.check_circle_rounded, color: Warna.ok, size: 18),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TekanMengecil(
                child: Opacity(
                  opacity: kunci ? 0.6 : 1,
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onTap,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'LANGKAH $no',
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.8, color: warna),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    langkah.judul,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Warna.tinta),
                                  ),
                                  if (langkah.keterangan.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(langkah.keterangan, style: const TextStyle(fontSize: 12, color: Warna.redup, height: 1.3)),
                                  ],
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(color: g.warna.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(g.ikon, size: 13, color: g.warna),
                                        const SizedBox(width: 4),
                                        Text(
                                          langkah.lewatWeb ? '${g.label} · halaman web' : g.label,
                                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: g.warna),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              langkah.lewatWeb ? Icons.open_in_new_rounded : Icons.chevron_right_rounded,
                              color: Warna.redup,
                              size: langkah.lewatWeb ? 20 : 24,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lembar bawah langkah materi: slide materi & bahan bacaan, bisa dibaca atau diunduh.
class _PilihanMateri extends StatefulWidget {
  const _PilihanMateri({required this.modul});

  final Modul modul;

  @override
  State<_PilihanMateri> createState() => _PilihanMateriState();
}

class _PilihanMateriState extends State<_PilihanMateri> {
  final _unduhan = const UnduhanLayanan();

  /// jenis -> jalur lokal (null kalau belum diunduh)
  final Map<String, String?> _lokal = {};

  /// jenis yang sedang diproses (baca/unduh)
  String? _proses;

  List<String> get _jenis => ['materi', if (widget.modul.bacaanUrl != null) 'bacaan'];

  @override
  void initState() {
    super.initState();
    _cekLokal();
  }

  Future<void> _cekLokal() async {
    for (final j in _jenis) {
      _lokal[j] = await _unduhan.jalurLokal(widget.modul.id, j);
    }
    if (mounted) setState(() {});
  }

  Future<void> _baca(String jenis) async {
    setState(() => _proses = jenis);
    try {
      final jalur = await _unduhan.berkasBaca(widget.modul, jenis);
      if (!mounted) return;
      setState(() => _proses = null);
      buka(
        context,
        PdfScreen(judul: 'Modul ${widget.modul.nomor} · ${UnduhanLayanan.namaJenis(jenis)}', jalurBerkas: jalur, modulId: widget.modul.id, jenis: jenis),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _proses = null);
      pesan(context, teksGalat(e), galat: true);
    }
  }

  Future<void> _unduh(String jenis) async {
    setState(() => _proses = jenis);
    try {
      final jalur = await _unduhan.unduh(widget.modul, jenis);
      if (!mounted) return;
      setState(() {
        _lokal[jenis] = jalur;
        _proses = null;
      });
      pesan(context, '${UnduhanLayanan.namaJenis(jenis)} tersimpan. Bisa dibuka tanpa internet.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _proses = null);
      pesan(context, teksGalat(e), galat: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Materi Modul ${widget.modul.nomor}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Warna.tinta),
            ),
            const SizedBox(height: 12),
            for (final j in _jenis) ...[_baris(j), const SizedBox(height: 10)],
          ],
        ),
      ),
    );
  }

  Widget _baris(String jenis) {
    final lokal = _lokal[jenis];
    final sibuk = _proses == jenis;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(jenis == 'bacaan' ? Icons.menu_book_rounded : Icons.slideshow_rounded, color: Warna.primer),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(UnduhanLayanan.namaJenis(jenis), style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(
                        lokal != null ? 'Sudah diunduh, bisa dibuka offline' : 'Belum diunduh',
                        style: TextStyle(fontSize: 12, color: lokal != null ? Warna.ok : Warna.redup),
                      ),
                    ],
                  ),
                ),
                if (sibuk) const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _proses != null ? null : () => _baca(jenis),
                    icon: const Icon(Icons.chrome_reader_mode_outlined, size: 18),
                    label: const Text('Baca'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _proses != null || lokal != null ? null : () => _unduh(jenis),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                    icon: Icon(lokal != null ? Icons.download_done_rounded : Icons.download_rounded, size: 18),
                    label: Text(lokal != null ? 'Tersimpan' : 'Unduh offline'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
