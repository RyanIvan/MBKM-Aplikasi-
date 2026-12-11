import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/animasi.dart';
import '../../core/rute.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../data/model/diskusi.dart';
import 'diskusi_layanan.dart';
import 'diskusi_widget.dart';
import 'topik_screen.dart';
import 'tulis_topik_screen.dart';

/// Tab "Diskusi": daftar topik tanya-jawab siswa dan guru.
class DiskusiScreen extends StatefulWidget {
  const DiskusiScreen({super.key, this.modulId, this.judul});

  /// Kalau diisi, hanya topik modul ini (dibuka dari detail modul).
  final int? modulId;
  final String? judul;

  @override
  State<DiskusiScreen> createState() => _DiskusiScreenState();
}

class _DiskusiScreenState extends State<DiskusiScreen> {
  static const _saringan = <(String, String?)>[('Semua', null), ('Belum dijawab', 'belum'), ('Pertanyaanku', 'saya'), ('Selesai', 'selesai')];

  final _cari = TextEditingController();
  Timer? _tunda;

  String? _status;
  List<Topik> _topik = [];
  List<RuangDiskusi> _ruang = [];
  int _total = 0;
  int _hal = 1;
  DateTime? _offline;
  bool _memuat = true;
  bool _memuatLagi = false;
  Object? _galat;
  int _nomorMinta = 0; // biar hasil permintaan lama tidak menimpa yang baru

  @override
  void initState() {
    super.initState();
    _muat();
    diskusiBerubah.addListener(_segarDiam);
  }

  void _segarDiam() {
    if (mounted) _muat(diam: true);
  }

  @override
  void dispose() {
    diskusiBerubah.removeListener(_segarDiam);
    _tunda?.cancel();
    _cari.dispose();
    super.dispose();
  }

  // Memuat ulang halaman pertama sesuai saringan dan kata kunci yang aktif.
  Future<void> _muat({bool diam = false}) async {
    final nomor = ++_nomorMinta;
    if (!diam) {
      setState(() {
        _memuat = true;
        _galat = null;
      });
    }
    try {
      final h = await DiskusiLayanan.daftar(status: _status, q: _cari.text, modulId: widget.modulId);
      if (!mounted || nomor != _nomorMinta) return;
      setState(() {
        _topik = h.topik;
        _total = h.total;
        if (h.ruang.isNotEmpty) _ruang = h.ruang;
        _offline = h.offline;
        _hal = 1;
        _galat = null;
        _memuat = false;
      });
    } catch (e) {
      if (!mounted || nomor != _nomorMinta) return;
      setState(() {
        _memuat = false;
        if (!diam || _topik.isEmpty) _galat = e;
      });
      if (diam && _topik.isNotEmpty) pesan(context, teksGalat(e), galat: true);
    }
  }

  // Mengambil halaman berikutnya lalu menambahkannya ke bawah daftar.
  Future<void> _muatBerikut() async {
    setState(() => _memuatLagi = true);
    try {
      final h = await DiskusiLayanan.daftar(status: _status, q: _cari.text, hal: _hal + 1, modulId: widget.modulId);
      if (!mounted) return;
      final ada = _topik.map((t) => t.id).toSet();
      setState(() {
        _topik = [..._topik, ...h.topik.where((t) => !ada.contains(t.id))];
        _total = h.total;
        _hal++;
      });
    } catch (e) {
      if (mounted) pesan(context, teksGalat(e), galat: true);
    } finally {
      if (mounted) setState(() => _memuatLagi = false);
    }
  }

  // Menunda pencarian sebentar supaya tidak memanggil server tiap huruf diketik.
  void _saatCari(String _) {
    _tunda?.cancel();
    _tunda = Timer(const Duration(milliseconds: 500), _muat);
  }

  // Membuka topik, lalu menyegarkan daftar saat kembali supaya jumlah balasan ikut terbaru.
  Future<void> _bukaTopik(int id) async {
    await buka(context, TopikScreen(topikId: id));
    if (mounted) _muat(diam: true);
  }

  // Membuka halaman tulis pertanyaan dan langsung menampilkan topik yang baru dibuat.
  Future<void> _tanya() async {
    final baru = await buka<Topik>(context, TulisTopikScreen(ruang: _ruang.isEmpty ? const [RuangDiskusi.umum] : _ruang, modulAwal: widget.modulId));
    if (baru == null || !mounted) return;
    pesan(context, 'Pertanyaanmu sudah terkirim');
    _muat(diam: true);
    _bukaTopik(baru.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.judul ?? 'Ruang Diskusi')),
      floatingActionButton: FloatingActionButton.extended(onPressed: _tanya, icon: const Icon(Icons.add_comment_outlined), label: const Text('Tanya')),
      body: Column(
        children: [
          // kotak cari
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _cari,
              onChanged: _saatCari,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _muat(),
              decoration: InputDecoration(
                hintText: 'Cari pertanyaan...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: ListenableBuilder(
                  listenable: _cari,
                  builder: (_, _) => _cari.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _cari.clear();
                            _muat();
                          },
                        ),
                ),
              ),
            ),
          ),
          // chip saringan
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: [
                for (final (label, nilai) in _saringan)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: _status == nilai,
                      onSelected: (_) {
                        if (_status == nilai) return;
                        setState(() {
                          _status = nilai;
                          _topik = [];
                        });
                        _muat();
                      },
                    ),
                  ),
              ],
            ),
          ),
          if (_offline != null) PitaOffline(waktu: _offline!),
          Expanded(child: _daftar()),
        ],
      ),
    );
  }

  // Menyusun isi daftar sesuai keadaan: memuat, gagal, kosong, atau berisi topik.
  Widget _daftar() {
    if (_memuat && _topik.isEmpty) return const Memuat();
    if (_galat != null && _topik.isEmpty) return Gagal(pesan: teksGalat(_galat!), cobaLagi: _muat);

    return RefreshIndicator(
      onRefresh: () => _muat(diam: true),
      child: _topik.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 60),
                Kosong(
                  ikon: Icons.forum_outlined,
                  teks: _cari.text.isNotEmpty || _status != null ? 'Tidak ada topik yang cocok.' : 'Belum ada diskusi. Yuk jadi yang pertama bertanya!',
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              itemCount: _topik.length + (_topik.length < _total ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                if (i == _topik.length) {
                  return Center(
                    child: _memuatLagi
                        ? const Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator())
                        : OutlinedButton(onPressed: _muatBerikut, child: const Text('Muat lagi')),
                  );
                }
                return Muncul(
                  key: ValueKey(_topik[i].id),
                  urutan: i,
                  child: TekanMengecil(
                    child: _KartuTopik(topik: _topik[i], ketuk: () => _bukaTopik(_topik[i].id)),
                  ),
                );
              },
            ),
    );
  }
}

/// Satu kartu topik di daftar diskusi.
class _KartuTopik extends StatelessWidget {
  const _KartuTopik({required this.topik, required this.ketuk});

  final Topik topik;
  final VoidCallback ketuk;

  @override
  Widget build(BuildContext context) {
    final t = topik;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: ketuk,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (t.disematkan)
                    const Padding(
                      padding: EdgeInsets.only(right: 6, top: 2),
                      child: Icon(Icons.push_pin_rounded, size: 16, color: Warna.aksen),
                    ),
                  Expanded(
                    child: Text(
                      t.judul,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Warna.tinta),
                    ),
                  ),
                  if (t.selesai)
                    const Padding(
                      padding: EdgeInsets.only(left: 6),
                      child: Icon(Icons.check_circle_rounded, size: 20, color: Warna.ok),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                t.isi,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Warna.redup, fontSize: 13),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      t.penulis.nama,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Warna.tinta),
                    ),
                  ),
                  if (t.penulis.guru) const LencanaGuru(),
                  const Spacer(),
                  Text(waktuLalu(t.aktivitasPada), style: const TextStyle(fontSize: 11, color: Warna.redup)),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  if (t.modulNomor != null) LabelKecil(ikon: Icons.menu_book_outlined, teks: 'Modul ${t.modulNomor}', warna: Warna.primer),
                  LabelKecil(ikon: Icons.groups_outlined, teks: t.ruangNama ?? 'Semua kelas'),
                  LabelKecil(ikon: Icons.chat_bubble_outline_rounded, teks: '${t.jumlahBalasan} balasan', warna: t.dijawabGuru ? Warna.ok : Warna.redup),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
