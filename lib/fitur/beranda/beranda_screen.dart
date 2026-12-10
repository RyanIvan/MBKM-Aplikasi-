import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/animasi.dart';
import '../../core/api_client.dart';
import '../../core/rute.dart';
import '../../core/sesi.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../data/model/modul.dart';
import '../../screens/notifikasi_screen.dart';
import '../modul/modul_detail_screen.dart';
import 'modul_layanan.dart';
import 'sampul_modul.dart';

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
  int _belumDibaca = 0;

  @override
  void initState() {
    super.initState();
    _muat();
    _muatNotif();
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

  // badge lonceng, gagal ya diem aja
  Future<void> _muatNotif() async {
    try {
      final j = await Api.i.get('/notifikasi', query: {'sejak': '0'});
      final n = (j['belum_dibaca'] as num?)?.toInt() ?? 0;
      if (mounted) setState(() => _belumDibaca = n);
    } catch (_) {}
  }

  Future<void> _segarkan() => Future.wait([_muat(), _muatNotif()]);

  Future<void> _bukaNotif() async {
    await buka(context, const NotifikasiScreen());
    _muatNotif();
  }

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
      isi = Gagal(
        pesan: _galat!,
        cobaLagi: () {
          setState(() => _galat = null);
          _segarkan();
        },
      );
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
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: PitaOffline(waktu: _waktuCache!),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (lanjut != null) ...[
                const Muncul(child: _JudulBagian('Lanjutkan belajar')),
                Muncul(
                  urutan: 1,
                  child: _KartuLanjut(modul: lanjut, onTap: () => _bukaModul(lanjut)),
                ),
                const SizedBox(height: 22),
              ] else if (terbit.isNotEmpty) ...[
                const Muncul(child: _KartuSelesaiSemua()),
                const SizedBox(height: 22),
              ],
              const Muncul(urutan: 2, child: _JudulBagian('Modul pembelajaran')),
              if (modul.isEmpty)
                const Kosong(ikon: Icons.menu_book_outlined, teks: 'Belum ada modul.')
              else
                for (final (i, m) in modul.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Muncul(
                      urutan: i + 3,
                      child: _KartuModul(modul: m, onTap: m.terbit ? () => _bukaModul(m) : null),
                    ),
                  ),
            ],
          ),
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
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            gradient: Warna.gradasiHero,
            borderRadius: BorderRadius.only(bottomLeft: Radius.circular(28), bottomRight: Radius.circular(28)),
          ),
          child: CustomPaint(
            painter: LatarJaringan(),
            child: Padding(
              padding: EdgeInsets.only(top: atas + 22, left: 24, right: 16, bottom: 80),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_sapaan, style: const TextStyle(color: Colors.white70, fontSize: 14)),
                        const SizedBox(height: 4),
                        Text(
                          nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Notifikasi',
                    onPressed: _bukaNotif,
                    icon: Badge(
                      isLabelVisible: _belumDibaca > 0,
                      backgroundColor: Warna.aksen,
                      textColor: Warna.tinta,
                      label: Text(_belumDibaca > 99 ? '99+' : '$_belumDibaca'),
                      child: const Icon(Icons.notifications_rounded, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: Text(
                      u?.inisial ?? 'S',
                      style: const TextStyle(color: Warna.primer, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // kartu progres numpang di bawah header
        Positioned(
          bottom: -46,
          left: 20,
          right: 20,
          child: Muncul(
            geser: 36,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [BoxShadow(color: Warna.hero.withValues(alpha: 0.12), blurRadius: 18, offset: const Offset(0, 6))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Progres Keseluruhan',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Warna.tinta),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Warna.permukaan2, borderRadius: BorderRadius.circular(20)),
                        child: Text(
                          kelas,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Warna.primer),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ProgresBergerak(nilai: rata / 100, tinggi: 8),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text('$beres dari ${terbit.length} modul terbit selesai', style: const TextStyle(fontSize: 12, color: Warna.redup)),
                      ),
                      AngkaNaik(
                        rata.round(),
                        akhiran: '%',
                        gaya: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Warna.primer),
                      ),
                    ],
                  ),
                ],
              ),
            ),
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
    child: Text(
      teks,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Warna.tinta),
    ),
  );
}

// kartu besar "Lanjutkan belajar": sampul modul + judul + progres
class _KartuLanjut extends StatelessWidget {
  final Modul modul;
  final VoidCallback onTap;

  const _KartuLanjut({required this.modul, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final persen = modul.persen ?? 0;
    final g = GayaSampul.untuk(modul.nomor);
    return TekanMengecil(
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: g.a.withValues(alpha: 0.28), blurRadius: 20, offset: const Offset(0, 8))],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 150, child: SampulModul(nomor: modul.nomor, besar: true)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 14, 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              modul.judul,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Warna.tinta),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              persen == 0 ? 'Belum dimulai · yuk mulai dari materi' : '$persen% selesai · lanjutkan langkah berikutnya',
                              style: const TextStyle(fontSize: 12, color: Warna.redup),
                            ),
                            const SizedBox(height: 10),
                            ProgresBergerak(nilai: persen / 100, warna: g.b),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      _TombolMain(warna: g.a),
                    ],
                  ),
                ),
              ],
            ),
          ),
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
      child: Row(
        children: [
          const Icon(Icons.emoji_events_rounded, color: Warna.aksen, size: 32),
          const SizedBox(width: 12),
          const Expanded(
            child: Text('Mantap! Semua modul yang sudah terbit sudah kamu selesaikan.', style: TextStyle(fontSize: 13, color: Warna.tinta)),
          ),
        ],
      ),
    ),
  );
}

// kartu modul: sampul kecil di kiri, judul + progres di kanan
class _KartuModul extends StatelessWidget {
  final Modul modul;
  final VoidCallback? onTap;

  const _KartuModul({required this.modul, this.onTap});

  @override
  Widget build(BuildContext context) {
    final persen = modul.persen ?? 0;
    final selesai = persen >= 100;
    final g = GayaSampul.untuk(modul.nomor);
    final kartu = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Warna.garis.withValues(alpha: 0.7)),
        boxShadow: [BoxShadow(color: Warna.hero.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 96,
                  child: SampulModul(nomor: modul.nomor, redup: !modul.terbit),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Text(
                              'MODUL ${modul.nomor}',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.8, color: modul.terbit ? g.a : Warna.redup),
                            ),
                            const Spacer(),
                            if (!modul.terbit)
                              _Label(modul.status == 'segera' ? 'Segera' : 'Terkunci')
                            else if (selesai)
                              const _Label('Tuntas', warna: Warna.ok),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          modul.judul,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Warna.tinta, height: 1.25),
                        ),
                        if ((modul.ringkasan ?? '').isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            modul.ringkasan!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: Warna.redup, height: 1.3),
                          ),
                        ],
                        if (modul.terbit) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: ProgresBergerak(nilai: persen / 100, warna: selesai ? Warna.ok : g.b),
                              ),
                              const SizedBox(width: 10),
                              if (selesai)
                                const Icon(Icons.check_circle_rounded, size: 16, color: Warna.ok)
                              else
                                AngkaNaik(
                                  persen,
                                  akhiran: '%',
                                  gaya: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: g.a),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    // modul belum terbit dibikin redup
    return modul.terbit ? TekanMengecil(child: kartu) : Opacity(opacity: 0.6, child: kartu);
  }
}

class _Label extends StatelessWidget {
  final String teks;
  final Color warna;

  const _Label(this.teks, {this.warna = Warna.redup});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: warna.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
    child: Text(
      teks,
      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: warna),
    ),
  );
}

// tombol play di kartu "Lanjutkan belajar", berdenyut pelan biar menarik mata
class _TombolMain extends StatefulWidget {
  final Color warna;

  const _TombolMain({required this.warna});

  @override
  State<_TombolMain> createState() => _TombolMainState();
}

class _TombolMainState extends State<_TombolMain> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: Tween(begin: 0.92, end: 1.08).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
    child: Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Warna.aksen,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Warna.aksen.withValues(alpha: 0.5), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Icon(Icons.play_arrow_rounded, color: widget.warna, size: 30),
    ),
  );
}
