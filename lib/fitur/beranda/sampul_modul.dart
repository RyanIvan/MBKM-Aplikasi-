import 'package:flutter/material.dart';

import '../../core/animasi.dart';

/// Gaya sampul tiap modul: dua warna gradasi, ikon utama, dua ikon kecil, dan label topik.
class GayaSampul {
  final Color a;
  final Color b;
  final IconData ikon;
  final List<IconData> kecil;
  final String topik;

  const GayaSampul(this.a, this.b, this.ikon, this.kecil, this.topik);

  static const _daftar = <int, GayaSampul>{
    1: GayaSampul(Color(0xFF16366E), Color(0xFF3F8BDB), Icons.lan_rounded, [Icons.router_rounded, Icons.tag_rounded], 'IP & Cisco'),
    2: GayaSampul(Color(0xFF0C4A57), Color(0xFF26A39C), Icons.account_tree_rounded, [Icons.hub_rounded, Icons.alt_route_rounded], 'VLAN & DHCP'),
    3: GayaSampul(Color(0xFF26296E), Color(0xFF5866D8), Icons.router_rounded, [Icons.terminal_rounded, Icons.settings_ethernet_rounded], 'MikroTik'),
    4: GayaSampul(Color(0xFF0A4F7A), Color(0xFF33B1E3), Icons.settings_input_antenna_rounded, [Icons.wifi_rounded, Icons.cell_tower_rounded], 'Wireless'),
    5: GayaSampul(Color(0xFF3D2470), Color(0xFF8C62D4), Icons.layers_rounded, [Icons.lan_rounded, Icons.router_rounded], 'VLAN'),
    6: GayaSampul(Color(0xFF124F34), Color(0xFF39A86A), Icons.speed_rounded, [Icons.tune_rounded, Icons.shield_rounded], 'Proxy & QoS'),
    7: GayaSampul(Color(0xFF0F3868), Color(0xFF2E8AD6), Icons.alt_route_rounded, [Icons.router_rounded, Icons.timeline_rounded], 'Routing'),
    8: GayaSampul(Color(0xFF6A3B08), Color(0xFFD9962A), Icons.public_rounded, [Icons.swap_horiz_rounded, Icons.router_rounded], 'NAT'),
    9: GayaSampul(Color(0xFF5A1A4E), Color(0xFFB9548F), Icons.hub_rounded, [Icons.grid_view_rounded, Icons.draw_rounded], 'Topologi'),
    10: GayaSampul(Color(0xFF1F2C4C), Color(0xFF6480B5), Icons.fact_check_rounded, [Icons.auto_awesome_rounded, Icons.description_rounded], 'Evaluasi'),
  };

  static GayaSampul untuk(int nomor) => _daftar[nomor] ?? _daftar[((nomor - 1) % 10) + 1]!;

  LinearGradient get gradasi => LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [a, b]);
}

/// Ilustrasi sampul modul (dipakai kartu beranda, detail modul, dan simulasi).
/// [besar] = versi banner lebar dengan label topik.
class SampulModul extends StatelessWidget {
  final int nomor;
  final bool besar;
  final bool redup;

  const SampulModul({super.key, required this.nomor, this.besar = false, this.redup = false});

  @override
  Widget build(BuildContext context) {
    final g = GayaSampul.untuk(nomor);
    return LayoutBuilder(
      builder: (context, c) {
        final s = c.maxHeight.isFinite ? c.maxHeight : 120.0;
        final kotak = besar ? s * 0.42 : s * 0.5;
        Widget sampul = DecoratedBox(
          decoration: BoxDecoration(gradient: g.gradasi),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(
                child: CustomPaint(painter: LatarJaringan(kerapatan: besar ? 1.4 : 1.1)),
              ),
              // nomor besar transparan di pojok
              Positioned(
                right: besar ? 16 : -4,
                bottom: besar ? -s * 0.12 : -s * 0.1,
                child: Text(
                  nomor.toString().padLeft(2, '0'),
                  style: TextStyle(fontSize: s * (besar ? 0.62 : 0.5), fontWeight: FontWeight.w900, color: Colors.white.withValues(alpha: 0.12), height: 1),
                ),
              ),
              // lingkaran cahaya di belakang ikon
              Positioned(
                left: besar ? 24 + kotak / 2 - s * 0.4 : c.maxWidth / 2 - s * 0.4,
                top: s * 0.1,
                child: Container(
                  width: s * 0.8,
                  height: s * 0.8,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.08)),
                ),
              ),
              Align(
                alignment: besar ? const Alignment(-1, 0) : Alignment.center,
                child: Padding(
                  padding: EdgeInsets.only(left: besar ? 24 : 0),
                  child: SizedBox(
                    width: kotak * 1.7,
                    height: kotak * 1.5,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: kotak,
                          height: kotak,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.95),
                            borderRadius: BorderRadius.circular(kotak * 0.28),
                            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: kotak * 0.3, offset: Offset(0, kotak * 0.08))],
                          ),
                          child: Icon(g.ikon, size: kotak * 0.56, color: g.a),
                        ),
                        Positioned(top: 0, right: 0, child: _ikonKecil(g.kecil[0], kotak * 0.36, const Color(0xFFF3C54D), g.a)),
                        Positioned(bottom: 0, left: 0, child: _ikonKecil(g.kecil[1], kotak * 0.32, Colors.white, g.a)),
                      ],
                    ),
                  ),
                ),
              ),
              if (besar)
                Positioned(
                  left: 24 + kotak * 1.7 + 14,
                  right: 16,
                  top: 0,
                  bottom: 0,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xFFF3C54D), borderRadius: BorderRadius.circular(20)),
                        child: Text(
                          'MODUL $nomor',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: g.a, letterSpacing: 1),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        g.topik,
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white, height: 1.1),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
        if (redup) {
          sampul = ColorFiltered(colorFilter: const ColorFilter.matrix(_abuAbu), child: sampul);
        }
        return sampul;
      },
    );
  }

  Widget _ikonKecil(IconData i, double d, Color isi, Color warna) => Container(
    width: d,
    height: d,
    decoration: BoxDecoration(
      color: isi,
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white, width: 2),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 6, offset: const Offset(0, 2))],
    ),
    child: Icon(i, size: d * 0.55, color: warna),
  );

  // matriks warna abu-abu untuk modul yang belum terbit
  static const _abuAbu = <double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0, //
    0, 0, 0, 1, 0,
  ];
}
