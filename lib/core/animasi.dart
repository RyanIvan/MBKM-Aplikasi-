import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'tema.dart';

/// Animasi kecil yang dipakai banyak halaman biar aplikasi terasa hidup.

/// Pindah halaman: halaman baru meluncur dari kanan, halaman lama mundur sedikit
/// dan diberi bayangan tipis. Hanya geser (tanpa memudarkan seluruh layar) supaya
/// tetap mulus di HP kelas menengah. Dipasang lewat pageTransitionsTheme di tema.
class TransisiGeser extends PageTransitionsBuilder {
  const TransisiGeser();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 380);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 320);

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    final masuk = CurvedAnimation(parent: animation, curve: Curves.easeOutQuart, reverseCurve: Curves.easeInCubic);
    final keluar = CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeOutQuart, reverseCurve: Curves.easeInCubic);
    return SlideTransition(
      position: Tween(begin: Offset.zero, end: const Offset(-0.28, 0)).animate(keluar),
      child: SlideTransition(
        position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(masuk),
        child: DecoratedBox(
          decoration: BoxDecoration(
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 16, offset: const Offset(-4, 0))],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Navigasi bawah dengan penanda pil yang meluncur ke tab yang dipilih.
/// Posisi pil dihitung dari lebar tiap slot, jadi selalu tepat di belakang ikon.
class NavBawah extends StatelessWidget {
  final int indeks;
  final List<(String, IconData, IconData)> tab;
  final ValueChanged<int> pilih;

  const NavBawah({super.key, required this.indeks, required this.tab, required this.pilih});

  static const _durasi = Duration(milliseconds: 380);
  static const _kurva = Curves.easeOutCubic;
  static const _pilL = 60.0, _pilT = 32.0, _atas = 10.0;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [BoxShadow(color: Warna.hero.withValues(alpha: 0.10), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.1, // label tab tidak membengkak kalau ukuran huruf HP besar
          child: SizedBox(
            height: 66,
            child: LayoutBuilder(
              builder: (context, c) {
                final slot = c.maxWidth / tab.length;
                return Stack(
                  children: [
                    AnimatedPositioned(
                      duration: _durasi,
                      curve: _kurva,
                      left: slot * indeks + (slot - _pilL) / 2,
                      top: _atas,
                      width: _pilL,
                      height: _pilT,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Warna.primer, Color(0xFF2E63B8)]),
                          borderRadius: BorderRadius.circular(_pilT / 2),
                          boxShadow: [BoxShadow(color: Warna.primer.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 3))],
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < tab.length; i++)
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => pilih(i),
                              child: Column(
                                children: [
                                  SizedBox(
                                    height: _atas + _pilT,
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: _atas),
                                      child: Center(
                                        child: TweenAnimationBuilder<Color?>(
                                          tween: ColorTween(end: i == indeks ? Colors.white : Warna.redup),
                                          duration: _durasi,
                                          builder: (_, warna, _) => Icon(i == indeks ? tab[i].$3 : tab[i].$2, size: 22, color: warna),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  AnimatedDefaultTextStyle(
                                    duration: _durasi,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: i == indeks ? FontWeight.w800 : FontWeight.w500,
                                      color: i == indeks ? Warna.primer : Warna.redup,
                                    ),
                                    child: Text(tab[i].$1, maxLines: 1, overflow: TextOverflow.fade, softWrap: false),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Isi daftar muncul satu per satu (memudar + naik sedikit). [urutan] = posisi di daftar.
class Muncul extends StatefulWidget {
  final int urutan;
  final Widget child;
  final double geser;

  const Muncul({super.key, this.urutan = 0, this.geser = 24, required this.child});

  @override
  State<Muncul> createState() => _MunculState();
}

class _MunculState extends State<Muncul> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  late final _a = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    // jeda dibatasi biar item ke-20 nggak nunggu kelamaan
    Future.delayed(Duration(milliseconds: 55 * math.min(widget.urutan, 8)), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _a,
    child: widget.child,
    builder: (_, child) => Opacity(
      opacity: _a.value,
      child: Transform.translate(offset: Offset(0, widget.geser * (1 - _a.value)), child: child),
    ),
  );
}

/// Kartu yang mengecil sedikit waktu ditekan, terasa seperti tombol.
class TekanMengecil extends StatefulWidget {
  final Widget child;

  const TekanMengecil({super.key, required this.child});

  @override
  State<TekanMengecil> createState() => _TekanMengecilState();
}

class _TekanMengecilState extends State<TekanMengecil> {
  bool _tekan = false;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => setState(() => _tekan = true),
    onPointerUp: (_) => setState(() => _tekan = false),
    onPointerCancel: (_) => setState(() => _tekan = false),
    child: AnimatedScale(scale: _tekan ? 0.97 : 1, duration: const Duration(milliseconds: 120), child: widget.child),
  );
}

/// Bilah progres yang terisi dari 0 sampai [nilai] (0..1).
class ProgresBergerak extends StatelessWidget {
  final double nilai;
  final double tinggi;
  final Color warna;
  final Color latar;

  const ProgresBergerak({super.key, required this.nilai, this.tinggi = 6, this.warna = Warna.primer, this.latar = Warna.garis});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: nilai.clamp(0, 1)),
    duration: const Duration(milliseconds: 900),
    curve: Curves.easeOutCubic,
    builder: (_, v, _) => ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: LinearProgressIndicator(value: v, minHeight: tinggi, backgroundColor: latar, valueColor: AlwaysStoppedAnimation(warna)),
    ),
  );
}

/// Angka yang menghitung naik, mis. persen progres.
class AngkaNaik extends StatelessWidget {
  final int nilai;
  final String akhiran;
  final TextStyle? gaya;

  const AngkaNaik(this.nilai, {super.key, this.akhiran = '', this.gaya});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: nilai.toDouble()),
    duration: const Duration(milliseconds: 900),
    curve: Curves.easeOutCubic,
    builder: (_, v, _) => Text('${v.round()}$akhiran', style: gaya),
  );
}

/// Motif simpul jaringan (seperti di logo) untuk latar header biru.
/// [fase] 0..1 bikin simpulnya berdenyut pelan; isi null kalau mau diam.
class LatarJaringan extends CustomPainter {
  final double? fase;
  final double kerapatan;

  LatarJaringan({this.fase, this.kerapatan = 1});

  // posisi simpul relatif (0..1), sengaja tetap biar tiap dibuka sama
  static const _titik = [
    Offset(0.08, 0.18),
    Offset(0.30, 0.08),
    Offset(0.52, 0.24),
    Offset(0.78, 0.10),
    Offset(0.95, 0.32),
    Offset(0.18, 0.52),
    Offset(0.42, 0.62),
    Offset(0.68, 0.48),
    Offset(0.88, 0.70),
    Offset(0.06, 0.86),
    Offset(0.34, 0.92),
    Offset(0.60, 0.84),
    Offset(0.82, 0.96),
  ];
  static const _sambung = [
    [0, 1],
    [1, 2],
    [2, 3],
    [3, 4],
    [0, 5],
    [5, 6],
    [6, 2],
    [6, 7],
    [7, 3],
    [7, 8],
    [4, 8],
    [5, 9],
    [9, 10],
    [10, 6],
    [10, 11],
    [11, 7],
    [11, 12],
    [12, 8],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    Offset p(int i) => Offset(_titik[i].dx * size.width, _titik[i].dy * size.height);
    final garis = Paint()
      ..color = Colors.white.withValues(alpha: 0.07 * kerapatan)
      ..strokeWidth = 1.2;
    for (final s in _sambung) {
      canvas.drawLine(p(s[0]), p(s[1]), garis);
    }
    for (var i = 0; i < _titik.length; i++) {
      final denyut = fase == null ? 0.5 : (math.sin((fase! + i / _titik.length) * 2 * math.pi) + 1) / 2;
      final kuning = i % 3 == 0;
      final warna = kuning ? Warna.aksen : Warna.biru;
      canvas.drawCircle(p(i), 4 + 6 * denyut, Paint()..color = warna.withValues(alpha: 0.10 * kerapatan));
      canvas.drawCircle(p(i), 3, Paint()..color = warna.withValues(alpha: (0.35 + 0.3 * denyut) * kerapatan));
    }
  }

  @override
  bool shouldRepaint(LatarJaringan old) => old.fase != fase || old.kerapatan != kerapatan;
}

/// Lambang MIKRO-NET di dalam lingkaran putih (dipakai splash, login, profil).
class LambangBulat extends StatelessWidget {
  final double ukuran;

  const LambangBulat({super.key, this.ukuran = 88});

  @override
  Widget build(BuildContext context) => Container(
    width: ukuran,
    height: ukuran,
    padding: EdgeInsets.all(ukuran * 0.16),
    decoration: BoxDecoration(
      color: Colors.white,
      shape: BoxShape.circle,
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: ukuran * 0.25, offset: Offset(0, ukuran * 0.06))],
    ),
    child: Image.asset('assets/lambang.png', fit: BoxFit.contain),
  );
}
