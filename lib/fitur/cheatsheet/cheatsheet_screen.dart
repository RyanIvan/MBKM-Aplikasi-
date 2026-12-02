import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../alat/widget_alat.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../data/db_lokal.dart';
import 'cheatsheet_logika.dart';

// cheat-sheet perintah mikrotik, isinya dari aset jadi jalan tanpa internet
class CheatSheetScreen extends StatefulWidget {
  const CheatSheetScreen({super.key});

  @override
  State<CheatSheetScreen> createState() => _CheatSheetScreenState();
}

class _CheatSheetScreenState extends State<CheatSheetScreen> {
  final _cari = TextEditingController();

  List<KartuCheat>? _semua;
  Set<String> _favorit = {};
  String? _galat;
  int? _modul;
  bool _hanyaFavorit = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() => _galat = null);
    try {
      final teks = await rootBundle.loadString('assets/konten/cheatsheet.json');
      final kartu = bacaKartu(jsonDecode(teks) as Map<String, dynamic>);
      // favorit gagal dibaca bukan masalah besar, anggap kosong saja
      Set<String> fav = {};
      try {
        fav = await DbLokal.i.favorit();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _semua = kartu;
        _favorit = fav;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _galat = 'Cheat-sheet gagal dibuka: $e');
    }
  }

  Future<void> _ubahFavorit(KartuCheat k) async {
    try {
      final jadi = await DbLokal.i.ubahFavorit(k.kunci);
      if (!mounted) return;
      setState(() {
        if (jadi) {
          _favorit.add(k.kunci);
        } else {
          _favorit.remove(k.kunci);
        }
      });
      pesan(context, jadi ? 'Ditambahkan ke favorit.' : 'Dihapus dari favorit.');
    } catch (e) {
      if (mounted) pesan(context, 'Favorit gagal disimpan.', galat: true);
    }
  }

  void _salin(KartuCheat k) {
    Clipboard.setData(ClipboardData(text: k.kode));
    pesan(context, 'Perintah "${k.judul}" disalin.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cheat-sheet MikroTik'),
        flexibleSpace: const LatarAppBarAlat(modul: 'Modul 3'),
      ),
      body: _isi(),
    );
  }

  Widget _isi() {
    if (_galat != null) return Gagal(pesan: _galat!, cobaLagi: _muat);
    final semua = _semua;
    if (semua == null) return const Memuat();

    final hasil = saring(semua, q: _cari.text, modul: _modul, favorit: _hanyaFavorit ? _favorit : null);
    final kelompok = kelompokkan(hasil);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            controller: _cari,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari perintah, mis. "ip address" atau "nat"',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _cari.text.isEmpty ? null : IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => setState(_cari.clear)),
            ),
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              ChoiceChip(label: const Text('Semua'), selected: _modul == null, onSelected: (_) => setState(() => _modul = null)),
              for (final m in daftarModul(semua)) ...[
                const SizedBox(width: 8),
                ChoiceChip(label: Text('P$m'), selected: _modul == m, onSelected: (_) => setState(() => _modul = _modul == m ? null : m)),
              ],
              const SizedBox(width: 8),
              FilterChip(
                avatar: Icon(_hanyaFavorit ? Icons.star_rounded : Icons.star_border_rounded, size: 18, color: const Color(0xFFB7791F)),
                label: Text('Favorit (${_favorit.length})'),
                selected: _hanyaFavorit,
                showCheckmark: false,
                onSelected: (v) => setState(() => _hanyaFavorit = v),
              ),
            ],
          ),
        ),
        Expanded(
          child: hasil.isEmpty
              ? Kosong(
                  ikon: _hanyaFavorit ? Icons.star_border_rounded : Icons.search_off_rounded,
                  teks: _hanyaFavorit && _favorit.isEmpty
                      ? 'Belum ada favorit.\nKetuk bintang di kartu buat menyimpan perintah yang sering dipakai.'
                      : 'Tidak ada perintah yang cocok.',
                )
              : ListView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    for (final g in kelompok) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 8),
                        child: Text(
                          'P${g.modul} · ${g.topik}  (${g.kartu.length})',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Warna.primer),
                        ),
                      ),
                      for (final k in g.kartu) ...[
                        _KartuPerintah(kartu: k, favorit: _favorit.contains(k.kunci), onSalin: () => _salin(k), onFavorit: () => _ubahFavorit(k)),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _KartuPerintah extends StatelessWidget {
  final KartuCheat kartu;
  final bool favorit;
  final VoidCallback onSalin;
  final VoidCallback onFavorit;

  const _KartuPerintah({required this.kartu, required this.favorit, required this.onSalin, required this.onFavorit});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 6, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          kartu.judul,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Warna.tinta),
                        ),
                        if (kartu.tahap.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(kartu.tahap, style: const TextStyle(fontSize: 12, color: Warna.redup)),
                          ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: favorit ? 'Hapus dari favorit' : 'Tandai favorit',
                  onPressed: onFavorit,
                  icon: Icon(favorit ? Icons.star_rounded : Icons.star_border_rounded, color: const Color(0xFFB7791F)),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (kartu.label.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: Warna.permukaan2, borderRadius: BorderRadius.circular(6)),
                      child: Text(
                        kartu.label,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Warna.primer),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(color: Warna.tinta, borderRadius: BorderRadius.circular(10)),
                    // Tombol salin punya kolom sendiri, jadi baris perintah yang panjang tidak tertimpa ikonnya.
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                            child: SelectableText(
                              kartu.kode,
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5, height: 1.45, color: Color(0xFFE6EDF7)),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 2, right: 2),
                          child: IconButton(
                            tooltip: 'Salin',
                            onPressed: onSalin,
                            icon: const Icon(Icons.copy_rounded, size: 18, color: Colors.white70),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (kartu.ket.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(kartu.ket, style: const TextStyle(fontSize: 13, color: Warna.redup, height: 1.4)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
