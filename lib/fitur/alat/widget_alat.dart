import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/animasi.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../beranda/sampul_modul.dart';

// Potongan UI yang dipakai semua alat. Warna tiap alat mengikuti modulnya
// (sama dengan sampul modul di beranda), dibagikan lewat WarnaAlat.

const jarak = SizedBox(height: 12);

Future<void> salinTeks(BuildContext context, String teks) async {
  await Clipboard.setData(ClipboardData(text: teks));
  HapticFeedback.lightImpact();
  if (context.mounted) pesan(context, 'Disalin ke clipboard');
}

/// Ikon dan keterangan singkat tiap alat, untuk header halaman alat.
const _infoAlat = <String, (IconData, String)>{
  'Konversi IP': (Icons.swap_horiz_rounded, 'Ubah IP desimal ↔ biner, lihat kelas dan jenisnya'),
  'Generator VLAN Cisco': (Icons.lan_rounded, 'Susun perintah VLAN, trunk, dan DHCP pool siap salin'),
  'Cek Satu Jaringan': (Icons.fact_check_rounded, 'Periksa apakah dua PC bisa saling ping'),
  'Titik Fokus & Link Budget': (Icons.wifi_tethering_rounded, 'Hitung titik fokus wajan dan perkiraan sinyal'),
  'VLAN MikroTik': (Icons.account_tree_rounded, 'Buat skrip bridge VLAN RouterOS v7'),
  'Kalkulator Bandwidth': (Icons.speed_rounded, 'Konversi satuan, bagi PCQ, perkirakan waktu unduh'),
  'Simulator Tabel Routing': (Icons.alt_route_rounded, 'Coba aturan longest prefix match'),
  'Generator NAT MikroTik': (Icons.public_rounded, 'Masquerade, src-nat, dan port forwarding'),
  'Kalkulator VLSM': (Icons.grid_view_rounded, 'Bagi network sesuai kebutuhan host tiap ruang'),
  'Audit Tabel IP': (Icons.rule_rounded, 'Temukan IP dobel, tumpang tindih, dan salah format'),
};

const _gayaUmum = GayaSampul(Warna.primer, Warna.biru, Icons.handyman_rounded, [], '');

GayaSampul _gayaModul(String? modul) {
  final n = int.tryParse((modul ?? '').replaceFirst('Modul ', ''));
  return n == null ? _gayaUmum : GayaSampul.untuk(n);
}

/// Warna modul untuk semua potongan UI di dalam satu halaman alat.
class WarnaAlat extends InheritedWidget {
  final GayaSampul gaya;

  const WarnaAlat({super.key, required this.gaya, required super.child});

  static GayaSampul dari(BuildContext context) => context.dependOnInheritedWidgetOfExactType<WarnaAlat>()?.gaya ?? _gayaUmum;

  @override
  bool updateShouldNotify(WarnaAlat old) => old.gaya != gaya;
}

/// Bungkus warna modul untuk halaman alat yang tidak memakai HalamanAlat (mis. alat bertab).
Widget warnaModul(String modul, Widget child) => WarnaAlat(gaya: _gayaModul(modul), child: child);

/// Kerangka halaman alat: header besar bergradasi (mengecil saat digulir) + isi.
class HalamanAlat extends StatelessWidget {
  final String judul;
  final String? modul;
  final List<Widget> children;

  const HalamanAlat({super.key, required this.judul, this.modul, required this.children});

  @override
  Widget build(BuildContext context) {
    final g = _gayaModul(modul);
    final info = _infoAlat[judul];
    return WarnaAlat(
      gaya: g,
      child: Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              pinned: true,
              expandedHeight: 210,
              backgroundColor: g.a,
              title: JudulAlat(judul: judul, modul: modul),
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.parallax,
                background: _HeaderAlat(gaya: g, ikon: info?.$1 ?? Icons.handyman_rounded, keterangan: info?.$2, modul: modul),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
              sliver: SliverList.list(children: children),
            ),
          ],
        ),
      ),
    );
  }
}

/// Isi header: motif jaringan, ikon alat yang melayang pelan, chip modul, dan keterangan.
class _HeaderAlat extends StatefulWidget {
  final GayaSampul gaya;
  final IconData ikon;
  final String? keterangan;
  final String? modul;

  const _HeaderAlat({required this.gaya, required this.ikon, this.keterangan, this.modul});

  @override
  State<_HeaderAlat> createState() => _HeaderAlatState();
}

class _HeaderAlatState extends State<_HeaderAlat> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.gaya;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: g.gradasi),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: LatarJaringan(kerapatan: 1.4))),
          Positioned(right: -30, bottom: -40, child: Icon(widget.ikon, size: 190, color: Colors.white.withValues(alpha: 0.08))),
          Positioned(
            left: 20,
            right: 20,
            bottom: 22,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // ikon alat melayang naik-turun
                AnimatedBuilder(
                  animation: _c,
                  builder: (_, child) => Transform.translate(offset: Offset(0, -4 * Curves.easeInOut.transform(_c.value)), child: child),
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 16, offset: const Offset(0, 6))],
                    ),
                    child: Icon(widget.ikon, color: g.a, size: 34),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(color: Warna.aksen, borderRadius: BorderRadius.circular(20)),
                        child: Text(
                          (widget.modul ?? 'Semua modul').toUpperCase(),
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.8, color: g.a),
                        ),
                      ),
                      if (widget.keterangan != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          widget.keterangan!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.35, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class JudulAlat extends StatelessWidget {
  final String judul;
  final String? modul;

  const JudulAlat({super.key, required this.judul, this.modul});

  @override
  Widget build(BuildContext context) => Text(judul, style: const TextStyle(fontWeight: FontWeight.w800));
}

/// Latar AppBar bergradasi warna modul (untuk alat yang memakai AppBar sendiri, mis. bertab).
class LatarAppBarAlat extends StatelessWidget {
  final String? modul;

  const LatarAppBarAlat({super.key, this.modul});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(gradient: _gayaModul(modul).gradasi),
    child: CustomPaint(painter: LatarJaringan(kerapatan: 1.2), size: Size.infinite),
  );
}

// ikon kartu ditebak dari judulnya
IconData _ikonBagian(String judul) {
  final j = judul.toLowerCase();
  if (j.contains('hasil') || j.contains('ringkas')) return Icons.insights_rounded;
  if (j.contains('saran')) return Icons.tips_and_updates_rounded;
  if (j.contains('perintah') || j.contains('skrip') || j.contains('konfigurasi')) return Icons.terminal_rounded;
  if (j.contains('vlan')) return Icons.account_tree_rounded;
  if (j.contains('route') || j.contains('rute') || j.contains('routing')) return Icons.alt_route_rounded;
  if (j.contains('ip') || j.contains('alamat') || j.contains('network') || j.contains('subnet')) return Icons.lan_rounded;
  if (j.contains('antena') || j.contains('wajan') || j.contains('sinyal') || j.contains('link')) return Icons.wifi_tethering_rounded;
  if (j.contains('kebutuhan') || j.contains('host')) return Icons.groups_rounded;
  if (j.contains('port') || j.contains('nat')) return Icons.swap_horiz_rounded;
  return Icons.tune_rounded;
}

/// Kartu berjudul dengan ikon berwarna. Muncul dengan animasi saat pertama tampil.
class Bagian extends StatelessWidget {
  final String judul;
  final List<Widget> children;
  final Widget? aksi;
  final IconData? ikon;

  const Bagian({super.key, required this.judul, required this.children, this.aksi, this.ikon});

  @override
  Widget build(BuildContext context) {
    final g = WarnaAlat.dari(context);
    return Muncul(
      geser: 18,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Warna.garis.withValues(alpha: 0.7)),
          boxShadow: [BoxShadow(color: g.a.withValues(alpha: 0.07), blurRadius: 14, offset: const Offset(0, 5))],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(gradient: g.gradasi, borderRadius: BorderRadius.circular(10)),
                  child: Icon(ikon ?? _ikonBagian(judul), color: Colors.white, size: 19),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    judul,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Warna.tinta),
                  ),
                ),
                ?aksi,
              ],
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

class Medan extends StatelessWidget {
  final TextEditingController kontrol;
  final String label;
  final String? petunjuk;
  final TextInputType? keyboard;
  final int baris;

  const Medan(this.kontrol, this.label, {super.key, this.petunjuk, this.keyboard, this.baris = 1});

  @override
  Widget build(BuildContext context) {
    final g = WarnaAlat.dari(context);
    final garis = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Warna.garis),
    );
    return TextField(
      controller: kontrol,
      keyboardType: baris > 1 ? TextInputType.multiline : keyboard,
      maxLines: baris,
      style: const TextStyle(fontWeight: FontWeight.w600, color: Warna.tinta),
      cursorColor: g.a,
      decoration: InputDecoration(
        labelText: label,
        hintText: petunjuk,
        isDense: true,
        filled: true,
        fillColor: const Color(0xFFF7FAFE),
        floatingLabelStyle: TextStyle(color: g.a, fontWeight: FontWeight.w700),
        hintStyle: const TextStyle(color: Color(0xFFA0AEC4), fontWeight: FontWeight.w400),
        enabledBorder: garis,
        border: garis,
        focusedBorder: garis.copyWith(borderSide: BorderSide(color: g.a, width: 1.8)),
      ),
    );
  }
}

/// Blok kode gaya terminal + tombol salin yang berubah jadi "Tersalin".
class BlokKode extends StatefulWidget {
  final String kode;
  final String judul;

  const BlokKode(this.kode, {super.key, this.judul = 'Perintah'});

  @override
  State<BlokKode> createState() => _BlokKodeState();
}

class _BlokKodeState extends State<BlokKode> {
  bool _tersalin = false;

  Future<void> _salin() async {
    await Clipboard.setData(ClipboardData(text: widget.kode));
    HapticFeedback.lightImpact();
    setState(() => _tersalin = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _tersalin = false);
  }

  @override
  Widget build(BuildContext context) {
    final baris = '\n'.allMatches(widget.kode).length + 1;
    return Muncul(
      geser: 18,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: const Color(0xFF0B1630),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: const Color(0xFF15244A),
              padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
              child: Row(
                children: [
                  for (final w in const [Color(0xFFFF5F57), Color(0xFFFEBC2E), Color(0xFF28C840)])
                    Container(
                      margin: const EdgeInsets.only(right: 6),
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: w, shape: BoxShape.circle),
                    ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${widget.judul} · $baris baris',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                    child: TextButton.icon(
                      key: ValueKey(_tersalin),
                      onPressed: _salin,
                      icon: Icon(_tersalin ? Icons.check_rounded : Icons.copy_rounded, size: 16),
                      label: Text(_tersalin ? 'Tersalin' : 'Salin'),
                      style: TextButton.styleFrom(
                        foregroundColor: _tersalin ? const Color(0xFF28C840) : Warna.aksen,
                        backgroundColor: Colors.white.withValues(alpha: 0.06),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: SelectableText(
                widget.kode,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5, height: 1.55, color: Color(0xFFE6EDF7)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class KotakGalat extends StatelessWidget {
  final String pesan;

  const KotakGalat(this.pesan, {super.key});

  @override
  Widget build(BuildContext context) => _Kotak(ikon: Icons.error_rounded, warna: Warna.bahaya, teks: pesan, goyang: true);
}

class KotakInfo extends StatelessWidget {
  final String teks;
  final IconData ikon;

  const KotakInfo(this.teks, {super.key, this.ikon = Icons.lightbulb_rounded});

  @override
  Widget build(BuildContext context) => _Kotak(ikon: ikon, warna: const Color(0xFF8A6100), teks: teks, latar: Warna.aksen);
}

class KotakOk extends StatelessWidget {
  final String teks;

  const KotakOk(this.teks, {super.key});

  @override
  Widget build(BuildContext context) => _Kotak(ikon: Icons.check_circle_rounded, warna: Warna.ok, teks: teks);
}

/// Kotak pesan berwarna. Galat bergoyang sebentar saat muncul supaya terlihat.
class _Kotak extends StatefulWidget {
  final IconData ikon;
  final Color warna;
  final Color? latar;
  final String teks;
  final bool goyang;

  const _Kotak({required this.ikon, required this.warna, required this.teks, this.latar, this.goyang = false});

  @override
  State<_Kotak> createState() => _KotakState();
}

class _KotakState extends State<_Kotak> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void initState() {
    super.initState();
    if (widget.goyang) {
      HapticFeedback.mediumImpact();
      _c.forward();
    }
  }

  @override
  void didUpdateWidget(_Kotak lama) {
    super.didUpdateWidget(lama);
    if (widget.goyang && lama.teks != widget.teks) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.latar ?? widget.warna;
    return Muncul(
      geser: 12,
      child: AnimatedBuilder(
        animation: _c,
        // goyang kiri-kanan yang makin lama makin kecil
        builder: (_, child) => Transform.translate(offset: Offset(8 * (1 - _c.value) * math.sin(_c.value * 6 * math.pi), 0), child: child),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: w.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: w.withValues(alpha: 0.35)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: widget.warna.withValues(alpha: 0.15), shape: BoxShape.circle),
                child: Icon(widget.ikon, size: 18, color: widget.warna),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    widget.teks,
                    style: TextStyle(color: widget.warna, height: 1.4, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Baris label: nilai. Nilai bisa diblok lalu disalin.
class BarisNilai extends StatelessWidget {
  final String label;
  final String nilai;
  final bool mono;

  const BarisNilai(this.label, this.nilai, {super.key, this.mono = false});

  @override
  Widget build(BuildContext context) {
    final g = WarnaAlat.dari(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFEDF2FA))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(label, style: const TextStyle(color: Warna.redup, fontSize: 13)),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: Align(
              alignment: Alignment.centerRight,
              child: mono
                  ? Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: g.a.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8)),
                      child: SelectableText(
                        nilai,
                        textAlign: TextAlign.right,
                        style: TextStyle(fontWeight: FontWeight.w800, color: g.a, fontSize: 13.5, fontFamily: 'monospace'),
                      ),
                    )
                  : SelectableText(
                      nilai,
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontWeight: FontWeight.w800, color: Warna.tinta, fontSize: 13.5),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol utama alat: lebar penuh, bergradasi warna modul, getar halus saat ditekan.
class TombolProses extends StatelessWidget {
  final String label;
  final IconData ikon;
  final VoidCallback onTekan;

  const TombolProses(this.label, {super.key, this.ikon = Icons.play_arrow_rounded, required this.onTekan});

  @override
  Widget build(BuildContext context) {
    final g = WarnaAlat.dari(context);
    return TekanMengecil(
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          gradient: g.gradasi,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: g.a.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              HapticFeedback.selectionClick();
              FocusScope.of(context).unfocus(); // tutup keyboard biar hasil kelihatan
              onTekan();
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(ikon, color: Colors.white),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
