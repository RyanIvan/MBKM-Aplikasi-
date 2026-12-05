import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../core/rute.dart';
import '../../core/sesi.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../data/model/modul.dart';
import '../modul/modul_detail_screen.dart';
import 'modul_layanan.dart';

// beranda siswa, desain ngikut beranda ryan (header + kartu progres)
class BerandaScreen extends StatefulWidget {
  const BerandaScreen({super.key});

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  final _layanan = const ModulLayanan();

  List<Modul>? _modul;
  DateTime? _waktuCache;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final h = await _layanan.daftar();
      if (!mounted) return;
      setState(() {
        _modul = h.data;
        _waktuCache = h.waktuCache;
        _galat = null;
      });
    } catch (e) {
      if (!mounted) return;
      // kalau data lama masih ada cukup kasih tau lewat snackbar
      if (_modul != null) {
        pesan(context, teksGalat(e), galat: true);
      } else {
        setState(() => _galat = teksGalat(e));
      }
    }
  }


  Future<void> _segarkan() => _muat();


  Future<void> _bukaModul(Modul m) async {
    await buka(context, ModulDetailScreen(modulId: m.id));
    _muat(); // progres bisa berubah
  }

  String get _sapaan {
    final jam = DateTime.now().hour;
    if (jam >= 3 && jam < 11) return 'Selamat pagi 👋';
    if (jam >= 11 && jam < 15) return 'Selamat siang 👋';
    if (jam >= 15 && jam < 18) return 'Selamat sore 👋';
    return 'Selamat malam 👋';
  }

  @override
  Widget build(BuildContext context) {
    final modul = _modul;
    Widget isi;
    if (modul == null && _galat == null) {
      isi = const Memuat();
    } else if (modul == null) {
      isi = Gagal(pesan: _galat!, cobaLagi: () {
        setState(() => _galat = null);
        _segarkan();
      });
    } else {
      isi = RefreshIndicator(onRefresh: _segarkan, child: _daftar(modul));
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(body: isi),
    );
  }

  Widget _daftar(List<Modul> modul) {
    final terbit = modul.where((m) => m.terbit).toList();
    final lanjut = terbit.where((m) => (m.persen ?? 0) < 100).firstOrNull;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        _header(terbit),
        const SizedBox(height: 62),
        if (_waktuCache != null)
          Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: ClipRRect(borderRadius: BorderRadius.circular(8), child: PitaOffline(waktu: _waktuCache!))),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (lanjut != null) ...[
              const _JudulBagian('Lanjutkan belajar'),
              _KartuLanjut(modul: lanjut, onTap: () => _bukaModul(lanjut)),
              const SizedBox(height: 22),
            ] else if (terbit.isNotEmpty) ...[
              const _KartuSelesaiSemua(),
              const SizedBox(height: 22),
            ],
            const _JudulBagian('Modul pembelajaran'),
            if (modul.isEmpty)
              const Kosong(ikon: Icons.menu_book_outlined, teks: 'Belum ada modul.')
            else
              for (final m in modul)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _KartuModul(modul: m, onTap: m.terbit ? () => _bukaModul(m) : null),
                ),
          ]),
        ),
      ],
    );
  }

  Widget _header(List<Modul> terbit) {
    final u = Sesi.i.pengguna;
    final nama = u?.nama ?? 'Siswa';
    final kelas = u?.kelas?.nama ?? 'Siswa';
    // rata-rata persen modul yang sudah terbit
    final rata = terbit.isEmpty ? 0.0 : terbit.fold<int>(0, (a, m) => a + (m.persen ?? 0)) / terbit.length;
    final beres = terbit.where((m) => (m.persen ?? 0) >= 100).length;
    final atas = MediaQuery.paddingOf(context).top;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.only(top: atas + 22, left: 24, right: 16, bottom: 80),
          decoration: const BoxDecoration(
            gradient: Warna.gradasiHero,
            borderRadius: BorderRadius.only(bottomLeft: Radius.circular(24), bottomRight: Radius.circular(24)),
          ),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_sapaan, style: const TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 4),
                Text(nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
              ]),
            ),
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: Text(u?.inisial ?? 'S', style: const TextStyle(color: Warna.primer, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ]),
        ),
        // kartu progres numpang di bawah header
        Positioned(
          bottom: -46,
          left: 20,
          right: 20,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Expanded(
                  child: Text('Progres Keseluruhan', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Warna.tinta)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Warna.permukaan2, borderRadius: BorderRadius.circular(20)),
                  child: Text(kelas, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Warna.primer)),
                ),
              ]),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: rata / 100,
                  minHeight: 8,
                  backgroundColor: Warna.garis,
                  valueColor: const AlwaysStoppedAnimation(Warna.primer),
                ),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: Text('$beres dari ${terbit.length} modul terbit selesai', style: const TextStyle(fontSize: 12, color: Warna.redup)),
                ),
                Text('${rata.round()}%', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Warna.primer)),
              ]),
            ]),
          ),
        ),
      ],
    );
  }
}

class _JudulBagian extends StatelessWidget {
  final String teks;

  const _JudulBagian(this.teks);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(teks, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Warna.tinta)),
      );
}

// kotak nomor modul, kayak "P1" di desain ryan
class _KotakNomor extends StatelessWidget {
  final Modul modul;

  const _KotakNomor(this.modul);

  @override
  Widget build(BuildContext context) => Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: modul.terbit ? Warna.permukaan2 : Warna.garis.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(10),
        ),
        child: modul.terbit
            ? Text('${modul.nomor}', style: const TextStyle(color: Warna.primer, fontWeight: FontWeight.bold, fontSize: 16))
            : const Icon(Icons.lock_outline_rounded, color: Warna.redup, size: 20),
      );
}

class _KartuLanjut extends StatelessWidget {
  final Modul modul;
  final VoidCallback onTap;

  const _KartuLanjut({required this.modul, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final persen = modul.persen ?? 0;
    return Card(
      color: Warna.hero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Warna.aksen, borderRadius: BorderRadius.circular(10)),
              child: Text('${modul.nomor}', style: const TextStyle(color: Warna.tinta, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(modul.judul, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 4),
                Text(persen == 0 ? 'Modul ${modul.nomor} · belum dimulai' : 'Modul ${modul.nomor} · $persen% selesai',
                    style: const TextStyle(fontSize: 11, color: Colors.white70)),
              ]),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.play_circle_fill_rounded, color: Warna.aksen, size: 32),
          ]),
        ),
      ),
    );
  }
}

class _KartuSelesaiSemua extends StatelessWidget {
  const _KartuSelesaiSemua();

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            const Icon(Icons.emoji_events_rounded, color: Warna.aksen, size: 32),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('Mantap! Semua modul yang sudah terbit sudah kamu selesaikan.', style: TextStyle(fontSize: 13, color: Warna.tinta)),
            ),
          ]),
        ),
      );
}

class _KartuModul extends StatelessWidget {
  final Modul modul;
  final VoidCallback? onTap;

  const _KartuModul({required this.modul, this.onTap});

  @override
  Widget build(BuildContext context) {
    final persen = modul.persen ?? 0;
    final kartu = Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _KotakNomor(modul),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Text(modul.judul, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Warna.tinta)),
                  ),
                  if (!modul.terbit) ...[
                    const SizedBox(width: 8),
                    _Label(modul.status == 'segera' ? 'Segera' : 'Terkunci'),
                  ],
                ]),
                if ((modul.ringkasan ?? '').isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(modul.ringkasan!, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Warna.redup)),
                ],
                if (modul.terbit) ...[
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: persen / 100,
                          minHeight: 6,
                          backgroundColor: Warna.garis,
                          valueColor: AlwaysStoppedAnimation(persen >= 100 ? Warna.ok : Warna.primer),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text('$persen%', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: persen >= 100 ? Warna.ok : Warna.primer)),
                  ]),
                ],
              ]),
            ),
          ]),
        ),
      ),
    );
    // modul belum terbit dibikin redup
    return modul.terbit ? kartu : Opacity(opacity: 0.55, child: kartu);
  }
}

class _Label extends StatelessWidget {
  final String teks;

  const _Label(this.teks);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: Warna.permukaan2, borderRadius: BorderRadius.circular(20)),
        child: Text(teks, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Warna.redup)),
      );
}
