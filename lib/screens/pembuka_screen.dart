import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/animasi.dart';
import '../core/tema.dart';

/// Layar pembuka beranimasi. Native splash (latar biru + lambang) langsung
/// disambung ke sini, jadi kelihatan seperti satu animasi utuh.
class PembukaScreen extends StatefulWidget {
  final Widget tujuan;

  const PembukaScreen({super.key, required this.tujuan});

  @override
  State<PembukaScreen> createState() => _PembukaScreenState();
}

class _PembukaScreenState extends State<PembukaScreen> with TickerProviderStateMixin {
  // urutan: lambang membesar -> judul naik -> tagline -> pindah halaman
  late final _utama = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700));
  late final _denyut = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat();

  late final _lambang = CurvedAnimation(
    parent: _utama,
    curve: const Interval(0.0, 0.45, curve: Curves.easeOutBack),
  );
  late final _cincin = CurvedAnimation(
    parent: _utama,
    curve: const Interval(0.05, 0.75, curve: Curves.easeOut),
  );
  late final _judul = CurvedAnimation(
    parent: _utama,
    curve: const Interval(0.35, 0.70, curve: Curves.easeOutCubic),
  );
  late final _tagline = CurvedAnimation(
    parent: _utama,
    curve: const Interval(0.55, 0.90, curve: Curves.easeOutCubic),
  );

  @override
  void initState() {
    super.initState();
    _utama.forward().then((_) => Future.delayed(const Duration(milliseconds: 350), _lanjut));
  }

  void _lanjut() {
    if (!mounted) return;
    final nav = Navigator.of(context);
    final ini = ModalRoute.of(context)!;
    final rute = PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 550),
      pageBuilder: (_, _, _) => widget.tujuan,
      transitionsBuilder: (_, a, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
        child: ScaleTransition(
          scale: Tween(begin: 1.04, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
          child: child,
        ),
      ),
    );
    // kalau notifikasi sempat membuka halaman di atas layar ini, cukup ganti layar ini di bawahnya
    if (ini.isCurrent) {
      nav.pushReplacement(rute);
    } else {
      nav.replace(oldRoute: ini, newRoute: rute);
    }
  }

  @override
  void dispose() {
    _utama.dispose();
    _denyut.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Warna.hero,
        body: Container(
          decoration: const BoxDecoration(gradient: Warna.gradasiHero),
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: Listenable.merge([_denyut, _utama]),
                  builder: (_, _) => CustomPaint(
                    painter: LatarJaringan(fase: _denyut.value, kerapatan: _cincin.value),
                  ),
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 220,
                      height: 220,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // dua cincin yang melebar dari lambang, kayak sinyal
                          for (final jeda in [0.0, 0.5])
                            AnimatedBuilder(
                              animation: _denyut,
                              builder: (_, _) {
                                final t = (_denyut.value + jeda) % 1.0;
                                return Opacity(
                                  opacity: (1 - t) * 0.5 * _cincin.value,
                                  child: Container(
                                    width: 120 + 100 * t,
                                    height: 120 + 100 * t,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Warna.aksen, width: 2),
                                    ),
                                  ),
                                );
                              },
                            ),
                          // mulai dari 0,8 (bukan 0) biar nyambung dari lambang di native splash
                          ScaleTransition(scale: Tween(begin: 0.8, end: 1.0).animate(_lambang), child: const LambangBulat(ukuran: 132)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _naik(
                      _judul,
                      const Text(
                        'MIKRONET',
                        style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: 4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _naik(_tagline, const Text('Belajar jaringan, praktik di genggaman', style: TextStyle(color: Colors.white70, fontSize: 14))),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: MediaQuery.paddingOf(context).bottom + 28,
                child: FadeTransition(
                  opacity: _tagline,
                  child: const Text(
                    'MBKM SMKN 1 Sawit',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54, fontSize: 12, letterSpacing: 1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _naik(Animation<double> a, Widget child) => AnimatedBuilder(
    animation: a,
    child: child,
    builder: (_, c) => Opacity(
      opacity: a.value,
      child: Transform.translate(offset: Offset(0, 18 * (1 - a.value)), child: c),
    ),
  );
}
