import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../data/model/praktikum.dart';
import 'praktikum_layanan.dart';

class PraktikumScreen extends StatefulWidget {
  const PraktikumScreen({super.key, required this.modulId, required this.judulModul});
  final int modulId;
  final String judulModul;

  @override
  State<PraktikumScreen> createState() => _PraktikumScreenState();
}

class _PraktikumScreenState extends State<PraktikumScreen> {
  final _layanan = const PraktikumLayanan();

  Praktikum? _p;
  DateTime? _waktuCache;
  String? _galat;

  PageController? _pc;
  int _hal = 0;
  int _maks = 0; // langkah terjauh yang tersimpan di server
  bool _selesai = false;
  bool _sudahPesanOffline = false;
  bool _mengirim = false;

  // centang checklist per nomor langkah, cuma di memori
  final Map<int, Set<int>> _centang = {};

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _pc?.dispose();
    super.dispose();
  }

  // --- muat data ---

  Future<void> _muat() async {
    try {
      final h = await _layanan.ambil(widget.modulId);
      if (!mounted) return;
      final p = h.data;
      final n = p.semuaLangkah.length;
      // lanjut dari langkah terakhir, kalau sudah selesai langsung ke ringkasan
      final awal = p.kemajuan.selesai ? n : (p.kemajuan.langkah - 1).clamp(0, n == 0 ? 0 : n - 1);
      _pc?.dispose();
      setState(() {
        _p = p;
        _waktuCache = h.waktuCache;
        _maks = p.kemajuan.langkah;
        _selesai = p.kemajuan.selesai;
        _hal = awal;
        _pc = PageController(initialPage: awal);
      });
      _saatPindah(awal);
    } catch (e) {
      if (mounted) setState(() => _galat = teksGalat(e));
    }
  }

  // --- simpan kemajuan ---

  void _saatPindah(int hal) {
    final n = _p?.semuaLangkah.length ?? 0;
    setState(() => _hal = hal);
    if (hal < n && hal + 1 > _maks) _kirim(langkah: hal + 1);
  }

  Future<bool> _kirim({required int langkah, bool selesai = false}) async {
    try {
      final k = await _layanan.catat(widget.modulId, langkah: langkah, selesai: selesai);
      if (mounted) {
        setState(() {
          _maks = k.langkah;
          _selesai = k.selesai;
        });
      }
      return true;
    } on ApiException catch (e) {
      if (!mounted) return false;
      if (e.offline) {
        // cukup sekali biar ga nyampah snackbar
        if (!_sudahPesanOffline || selesai) pesan(context, 'Lagi offline, kemajuan belum tersimpan ke server.');
        _sudahPesanOffline = true;
      } else {
        pesan(context, e.pesan, galat: true);
      }
      return false;
    }
  }

  Future<void> _tandaiSelesai() async {
    final n = _p!.semuaLangkah.length;
    setState(() => _mengirim = true);
    final ok = await _kirim(langkah: n, selesai: true);
    if (!mounted) return;
    setState(() => _mengirim = false);
    if (ok) pesan(context, 'Mantap, praktikum selesai!');
  }

  void _ke(int hal) => _pc?.animateToPage(hal, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);

  // --- tampilan utama ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Praktikum'),
          Text(widget.judulModul, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: Colors.white70)),
        ]),
      ),
      body: _badan(),
    );
  }

  Widget _badan() {
    final p = _p;
    if (p == null && _galat == null) return const Memuat();
    if (p == null) {
      return Gagal(pesan: _galat!, cobaLagi: () {
        setState(() => _galat = null);
        _muat();
      });
    }
    final langkah = p.semuaLangkah;
    if (langkah.isEmpty) return const Kosong(ikon: Icons.science_outlined, teks: 'Panduan praktikum belum ada isinya.');
    final n = langkah.length;
    final diRingkasan = _hal >= n;

    return Column(children: [
      if (_waktuCache != null) PitaOffline(waktu: _waktuCache!),
      _InfoPraktikum(p: p),
      // --- progres ---
      Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(diRingkasan ? 'Ringkasan' : 'Langkah ${_hal + 1} dari $n',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Warna.redup)),
            ),
            Text(_selesai ? 'Selesai' : 'Tersimpan: $_maks/$n', style: TextStyle(fontSize: 12, color: _selesai ? Warna.ok : Warna.redup)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: diRingkasan ? 1 : (_hal + 1) / n,
              minHeight: 6,
              backgroundColor: Warna.garis,
              valueColor: AlwaysStoppedAnimation(_selesai ? Warna.ok : Warna.primer),
            ),
          ),
        ]),
      ),
      const Divider(height: 1, color: Warna.garis),
      Expanded(
        child: PageView.builder(
          controller: _pc,
          itemCount: n + 1,
          onPageChanged: _saatPindah,
          itemBuilder: (context, i) {
            if (i == n) return _ringkasan(p);
            final l = langkah[i];
            return _HalamanLangkah(
              langkah: l,
              tahap: _tahapDari(p, l),
              total: n,
              centang: _centang[l.no] ?? const {},
              ubahCentang: (k) => setState(() {
                final s = _centang.putIfAbsent(l.no, () => <int>{});
                if (!s.remove(k)) s.add(k);
              }),
            );
          },
        ),
      ),
      _tombolBawah(n),
    ]);
  }

  String _tahapDari(Praktikum p, LangkahPraktikum l) {
    for (final t in p.tahap) {
      if (t.langkah.contains(l)) return t.judul;
    }
    return '';
  }

  // --- tombol sebelumnya / berikutnya ---

  Widget _tombolBawah(int n) {
    final terakhir = _hal == n - 1;
    final diRingkasan = _hal >= n;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Warna.garis))),
        child: Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _hal == 0 ? null : () => _ke(_hal - 1),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
              icon: const Icon(Icons.chevron_left_rounded),
              label: const Text('Sebelumnya'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: diRingkasan
                ? FilledButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: const Text('Ke modul'),
                  )
                : terakhir
                    ? FilledButton.icon(
                        onPressed: _mengirim
                            ? null
                            : () async {
                                if (!_selesai) await _tandaiSelesai();
                                _ke(n);
                              },
                        style: FilledButton.styleFrom(backgroundColor: Warna.ok),
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Selesai'),
                      )
                    : FilledButton.icon(
                        onPressed: () => _ke(_hal + 1),
                        icon: const Icon(Icons.chevron_right_rounded),
                        label: const Text('Berikutnya'),
                        iconAlignment: IconAlignment.end,
                      ),
          ),
        ]),
      ),
    );
  }

  // --- halaman ringkasan: masalah & tantangan ---

  Widget _ringkasan(Praktikum p) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      Card(
        color: _selesai ? Warna.ok.withValues(alpha: 0.08) : Warna.permukaan2,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Icon(_selesai ? Icons.verified_rounded : Icons.flag_rounded, size: 44, color: _selesai ? Warna.ok : Warna.primer),
            const SizedBox(height: 8),
            Text(_selesai ? 'Praktikum selesai!' : 'Ringkasan praktikum',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Warna.tinta)),
            const SizedBox(height: 4),
            Text(
              _selesai
                  ? 'Lanjut kumpulkan foto hasil praktikum di langkah Pengumpulan.'
                  : 'Kalau semua langkah sudah kamu baca, tandai praktikum ini selesai.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Warna.redup),
            ),
            if (!_selesai) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _mengirim ? null : _tandaiSelesai,
                icon: const Icon(Icons.check_rounded),
                label: const Text('Tandai praktikum selesai'),
              ),
            ],
          ]),
        ),
      ),
      if (p.masalah.isNotEmpty) ...[
        const _JudulBagian(ikon: Icons.build_circle_outlined, teks: 'Kalau ada masalah'),
        for (final m in p.masalah) _KartuMasalah(baris: m),
      ],
      if (p.tantangan.isNotEmpty) ...[
        const _JudulBagian(ikon: Icons.emoji_events_outlined, teks: 'Tantangan'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = 0; i < p.tantangan.length; i++)
                Padding(
                  padding: EdgeInsets.only(bottom: i == p.tantangan.length - 1 ? 0 : 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    CircleAvatar(
                      radius: 11,
                      backgroundColor: Warna.aksen,
                      child: Text('${i + 1}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Warna.tinta)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(p.tantangan[i], style: const TextStyle(fontSize: 13, height: 1.45))),
                  ]),
                ),
            ]),
          ),
        ),
      ],
      const SizedBox(height: 12),
      TextButton.icon(
        onPressed: () => _ke(0),
        icon: const Icon(Icons.replay_rounded),
        label: const Text('Baca ulang dari langkah 1'),
      ),
    ]);
  }
}

// --- info praktikum (bisa dilipat) ---

class _InfoPraktikum extends StatelessWidget {
  const _InfoPraktikum({required this.p});
  final Praktikum p;

  @override
  Widget build(BuildContext context) {
    final tinggiMaks = MediaQuery.sizeOf(context).height * 0.45;
    return Material(
      color: Colors.white,
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        leading: const Icon(Icons.science_rounded, color: Warna.primer),
        title: Text(p.judul, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Warna.tinta)),
        subtitle: Text(
          [if (p.durasi != null) p.durasi!, 'ketuk untuk tujuan & alat'].join(' · '),
          style: const TextStyle(fontSize: 12, color: Warna.redup),
        ),
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: tinggiMaks),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if ((p.sub ?? '').isNotEmpty) Text(p.sub!, style: const TextStyle(fontSize: 13, height: 1.45, color: Warna.redup)),
                if (p.tujuan.isNotEmpty) ...[
                  const _SubJudul('Tujuan'),
                  for (final t in p.tujuan) _Butir(teks: t, ikon: Icons.flag_outlined),
                ],
                if (p.alat.isNotEmpty) ...[
                  const _SubJudul('Alat dan bahan'),
                  for (final a in p.alat) _Butir(teks: a, ikon: Icons.handyman_outlined),
                ],
                if (p.topologiGambar != null) ...[
                  const _SubJudul('Topologi'),
                  _GambarJaringan(url: p.topologiGambar!),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

// --- satu halaman langkah ---

class _HalamanLangkah extends StatelessWidget {
  const _HalamanLangkah({required this.langkah, required this.tahap, required this.total, required this.centang, required this.ubahCentang});
  final LangkahPraktikum langkah;
  final String tahap;
  final int total;
  final Set<int> centang;
  final void Function(int) ubahCentang;

  @override
  Widget build(BuildContext context) {
    final l = langkah;
    return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
      if (tahap.isNotEmpty)
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: Warna.permukaan2, borderRadius: BorderRadius.circular(20)),
            child: Text(tahap, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Warna.primer)),
          ),
        ),
      const SizedBox(height: 8),
      Text('Langkah ${l.no} dari $total', style: const TextStyle(fontSize: 12, color: Warna.redup)),
      const SizedBox(height: 4),
      Text(l.judul, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Warna.tinta)),
      const SizedBox(height: 10),
      if (l.isi.isNotEmpty) Text(l.isi, style: const TextStyle(fontSize: 14, height: 1.55, color: Warna.tinta)),
      for (final g in l.gambar) ...[
        const SizedBox(height: 12),
        _GambarJaringan(url: g),
      ],
      if (l.kode != null && l.kode!.isNotEmpty) ...[
        const SizedBox(height: 14),
        _BlokKode(kode: l.kode!, label: l.kodeLabel),
      ],
      if (l.tabelBaris.isNotEmpty) ...[
        const SizedBox(height: 14),
        _Tabel(kolom: l.tabelKolom, baris: l.tabelBaris),
      ],
      if (l.catatan != null && l.catatan!.isNotEmpty) ...[
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Warna.aksen.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Warna.aksen.withValues(alpha: 0.6)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.lightbulb_outline_rounded, size: 20, color: Warna.tinta),
            const SizedBox(width: 8),
            Expanded(child: Text(l.catatan!, style: const TextStyle(fontSize: 13, height: 1.45, color: Warna.tinta))),
          ]),
        ),
      ],
      if (l.cek.isNotEmpty) ...[
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 2),
                child: Text('Cek dulu sebelum lanjut', style: TextStyle(fontWeight: FontWeight.bold, color: Warna.tinta)),
              ),
              for (var i = 0; i < l.cek.length; i++)
                CheckboxListTile(
                  dense: true,
                  value: centang.contains(i),
                  onChanged: (_) => ubahCentang(i),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(l.cek[i], style: const TextStyle(fontSize: 13)),
                ),
            ]),
          ),
        ),
      ],
    ]);
  }
}

// --- potongan kecil ---

class _GambarJaringan extends StatelessWidget {
  const _GambarJaringan({required this.url});
  final String url;

  void _perbesar(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (c) => Dialog(
        insetPadding: const EdgeInsets.all(8),
        child: Stack(children: [
          InteractiveViewer(maxScale: 5, child: Image.network(url, errorBuilder: (_, _, _) => const SizedBox(height: 120))),
          Positioned(right: 4, top: 4, child: IconButton.filledTonal(onPressed: () => Navigator.pop(c), icon: const Icon(Icons.close))),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _perbesar(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          color: Colors.white,
          child: Image.network(
            url,
            fit: BoxFit.contain,
            loadingBuilder: (_, anak, prog) => prog == null
                ? anak
                : const SizedBox(height: 160, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
            errorBuilder: (_, _, _) => Container(
              height: 110,
              color: Warna.permukaan2,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(12),
              child: const Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.image_not_supported_outlined, color: Warna.redup),
                SizedBox(height: 6),
                Text('Gambar tidak bisa dimuat (butuh internet).', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Warna.redup)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _BlokKode extends StatelessWidget {
  const _BlokKode({required this.kode, this.label});
  final String kode;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: const Color(0xFF0B1630), borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 4, 0),
          child: Row(children: [
            const Icon(Icons.terminal_rounded, size: 16, color: Warna.aksen),
            const SizedBox(width: 6),
            Expanded(child: Text(label ?? 'Perintah', style: const TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w600))),
            IconButton(
              tooltip: 'Salin',
              icon: const Icon(Icons.copy_rounded, size: 18, color: Colors.white70),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: kode));
                if (context.mounted) pesan(context, 'Kode disalin.');
              },
            ),
          ]),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          child: SelectableText(kode, style: const TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.5, color: Color(0xFFE6EDF7))),
        ),
      ]),
    );
  }
}

class _Tabel extends StatelessWidget {
  const _Tabel({required this.kolom, required this.baris});
  final List<String> kolom;
  final List<List<String>> baris;

  @override
  Widget build(BuildContext context) {
    final lebar = [kolom.length, for (final b in baris) b.length].reduce((a, b) => a > b ? a : b);
    String sel(List<String> b, int i) => i < b.length ? b[i] : '';
    Widget isi(String t, {bool tebal = false}) => ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: Text(t, style: TextStyle(fontSize: 12, fontWeight: tebal ? FontWeight.bold : FontWeight.normal, color: Warna.tinta)),
        );
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Warna.garis)),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(Warna.permukaan2),
          headingRowHeight: kolom.isEmpty ? 0 : 40,
          dataRowMinHeight: 36,
          dataRowMaxHeight: double.infinity,
          columnSpacing: 18,
          horizontalMargin: 12,
          columns: [for (var i = 0; i < lebar; i++) DataColumn(label: isi(sel(kolom, i), tebal: true))],
          rows: [
            for (final b in baris) DataRow(cells: [for (var i = 0; i < lebar; i++) DataCell(isi(sel(b, i)))]),
          ],
        ),
      ),
    );
  }
}

class _KartuMasalah extends StatelessWidget {
  const _KartuMasalah({required this.baris});
  final List<String> baris;

  @override
  Widget build(BuildContext context) {
    const label = ['Gejala', 'Penyebab', 'Solusi'];
    final warna = [Warna.bahaya, Warna.redup, Warna.ok];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < baris.length && i < 3; i++)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(
                    width: 72,
                    child: Text(label[i], style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: warna[i])),
                  ),
                  Expanded(
                    child: Text(baris[i], style: TextStyle(fontSize: 13, height: 1.4, fontWeight: i == 0 ? FontWeight.w600 : FontWeight.normal)),
                  ),
                ]),
              ),
          ]),
        ),
      ),
    );
  }
}

class _JudulBagian extends StatelessWidget {
  const _JudulBagian({required this.ikon, required this.teks});
  final IconData ikon;
  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
        child: Row(children: [
          Icon(ikon, size: 20, color: Warna.primer),
          const SizedBox(width: 8),
          Text(teks, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Warna.tinta)),
        ]),
      );
}

class _SubJudul extends StatelessWidget {
  const _SubJudul(this.teks);
  final String teks;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 6),
        child: Text(teks, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Warna.tinta)),
      );
}

class _Butir extends StatelessWidget {
  const _Butir({required this.teks, required this.ikon});
  final String teks;
  final IconData ikon;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 2), child: Icon(ikon, size: 15, color: Warna.primer)),
          const SizedBox(width: 8),
          Expanded(child: Text(teks, style: const TextStyle(fontSize: 13, height: 1.4))),
        ]),
      );
}
