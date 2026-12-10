import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../data/model/diskusi.dart';
import 'diskusi_layanan.dart';
import 'diskusi_widget.dart';

/// Isi satu topik diskusi beserta balasannya. Bisa dibuka dari notifikasi, jadi memuat sendiri dari id.
class TopikScreen extends StatefulWidget {
  const TopikScreen({super.key, required this.topikId});
  final int topikId;

  @override
  State<TopikScreen> createState() => _TopikScreenState();
}

class _TopikScreenState extends State<TopikScreen> with WidgetsBindingObserver {
  final _balasan = TextEditingController();
  final _gulir = ScrollController();

  Topik? _topik;
  DateTime? _offline;
  Object? _galat;
  bool _ikut = false;
  int _jumlahIkut = 0;
  bool _sibukIkut = false;
  bool _mengirim = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _muat();
  }

  // Balik ke aplikasi (mis. dari notifikasi): ambil balasan terbaru.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _topik != null) _muat(diam: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _balasan.dispose();
    _gulir.dispose();
    super.dispose();
  }

  // Mengambil topik dan balasannya dari server (atau cache saat offline).
  Future<void> _muat({bool diam = false}) async {
    if (!diam) setState(() => _galat = null);
    try {
      final h = await DiskusiLayanan.detail(widget.topikId);
      if (!mounted) return;
      setState(() {
        _topik = h.topik;
        _offline = h.offline;
        _ikut = h.topik.sayaIkut;
        _jumlahIkut = h.topik.jumlahIkut;
        _galat = null;
      });
    } catch (e) {
      if (!mounted) return;
      if (_topik == null) {
        setState(() => _galat = e);
      } else {
        pesan(context, teksGalat(e), galat: true);
      }
    }
  }

  // Menekan "Saya juga ingin tahu" untuk ikut atau berhenti mengikuti topik.
  Future<void> _ubahIkut() async {
    setState(() => _sibukIkut = true);
    try {
      final ikut = await DiskusiLayanan.ikut(widget.topikId);
      if (!mounted) return;
      setState(() {
        if (ikut != _ikut) _jumlahIkut += ikut ? 1 : -1;
        _ikut = ikut;
      });
      pesan(context, ikut ? 'Oke, kamu ikut topik ini' : 'Berhenti mengikuti topik ini');
    } on ApiException catch (e) {
      if (mounted) pesan(context, e.pesan, galat: true);
    } finally {
      if (mounted) setState(() => _sibukIkut = false);
    }
  }

  // Mengirim balasan baru lalu memuat ulang dan menggulir ke balasan paling bawah.
  Future<void> _kirimBalasan() async {
    final isi = _balasan.text.trim();
    if (isi.length < 2) {
      pesan(context, 'Tulis balasanmu dulu (minimal 2 huruf).', galat: true);
      return;
    }
    setState(() => _mengirim = true);
    try {
      await DiskusiLayanan.balas(widget.topikId, isi);
      _balasan.clear();
      if (mounted) FocusScope.of(context).unfocus();
      await _muat(diam: true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_gulir.hasClients) {
          _gulir.animateTo(_gulir.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
        }
      });
    } on ApiException catch (e) {
      if (mounted) pesan(context, e.pesan, galat: true); // 429 juga lewat sini
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Diskusi')),
      body: _isi(),
    );
  }

  // Menyusun badan halaman sesuai keadaan memuat, gagal, atau berisi.
  Widget _isi() {
    if (_topik == null) {
      if (_galat != null) {
        final hilang = _galat is ApiException && (_galat as ApiException).kode == 404;
        return Gagal(pesan: teksGalat(_galat!), cobaLagi: hilang ? null : _muat);
      }
      return const Memuat();
    }
    final t = _topik!;
    return Column(children: [
      if (_offline != null) PitaOffline(waktu: _offline!),
      Expanded(
        child: RefreshIndicator(
          onRefresh: () => _muat(diam: true),
          child: ListView(
            controller: _gulir,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            children: [
              _kepala(t),
              const SizedBox(height: 18),
              Text('${t.balasan.length} balasan', style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta)),
              const SizedBox(height: 10),
              if (t.balasan.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text('Belum ada balasan. Tunggu guru atau teman menjawab ya.', textAlign: TextAlign.center, style: TextStyle(color: Warna.redup)),
                ),
              for (final b in t.balasan) _Gelembung(balasan: b),
            ],
          ),
        ),
      ),
      _kolomBalas(),
    ]);
  }

  // Kartu isi topik di bagian atas, beserta tombol ikut.
  Widget _kepala(Topik t) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (t.disematkan) const Padding(padding: EdgeInsets.only(right: 6, top: 3), child: Icon(Icons.push_pin_rounded, size: 18, color: Warna.aksen)),
            Expanded(child: Text(t.judul, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Warna.tinta))),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Flexible(child: Text(t.penulis.nama, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, color: Warna.tinta))),
            if (t.penulis.guru) const LencanaGuru(),
            const SizedBox(width: 8),
            Text(tanggalPendek(t.dibuatPada), style: const TextStyle(fontSize: 12, color: Warna.redup)),
          ]),
          const SizedBox(height: 6),
          Wrap(spacing: 12, runSpacing: 4, children: [
            if (t.modulNomor != null) LabelKecil(ikon: Icons.menu_book_outlined, teks: 'Modul ${t.modulNomor}', warna: Warna.primer),
            LabelKecil(ikon: Icons.groups_outlined, teks: t.ruangNama ?? 'Semua kelas'),
            if (t.selesai) const LabelKecil(ikon: Icons.check_circle_rounded, teks: 'Selesai', warna: Warna.ok),
          ]),
          const Divider(height: 24),
          SelectableText(t.isi, style: const TextStyle(fontSize: 15, height: 1.45, color: Warna.tinta)),
          const SizedBox(height: 14),
          if (!t.milikSaya)
            Row(children: [
              _ikut
                  ? FilledButton.tonalIcon(
                      onPressed: _sibukIkut || _offline != null ? null : _ubahIkut,
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Saya juga ingin tahu'),
                    )
                  : OutlinedButton.icon(
                      onPressed: _sibukIkut || _offline != null ? null : _ubahIkut,
                      icon: const Icon(Icons.lightbulb_outline_rounded),
                      label: const Text('Saya juga ingin tahu'),
                    ),
              const SizedBox(width: 10),
              if (_jumlahIkut > 0) Text('$_jumlahIkut orang', style: const TextStyle(fontSize: 12, color: Warna.redup)),
            ]),
          if (t.milikSaya || _ikut)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: LabelKecil(ikon: Icons.notifications_active_outlined, teks: 'Kamu akan dapat notifikasi kalau ada balasan baru'),
            ),
        ]),
      ),
    );
  }

  // Kolom ketik balasan yang menempel di bawah layar.
  Widget _kolomBalas() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Warna.garis))),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _balasan,
              minLines: 1,
              maxLines: 5,
              maxLength: 3000,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Tulis balasan...', counterText: '', isDense: true),
            ),
          ),
          const SizedBox(width: 6),
          IconButton.filled(
            onPressed: _mengirim ? null : _kirimBalasan,
            icon: _mengirim
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.send_rounded),
          ),
        ]),
      ),
    );
  }
}

/// Satu balasan bergaya chat: milik sendiri di kanan, guru berlatar biru muda, jawaban terpilih diberi tanda.
class _Gelembung extends StatelessWidget {
  const _Gelembung({required this.balasan});

  final Balasan balasan;

  @override
  Widget build(BuildContext context) {
    final b = balasan;
    final guru = b.penulis.guru;
    final latar = guru ? Warna.permukaan2 : (b.milikSaya ? Warna.aksen.withValues(alpha: 0.15) : Colors.white);
    final garis = b.terpilih ? Warna.ok : Warna.garis;

    return Align(
      alignment: b.milikSaya ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.85),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: latar,
            border: Border.all(color: garis, width: b.terpilih ? 1.6 : 1),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(14),
              topRight: const Radius.circular(14),
              bottomLeft: Radius.circular(b.milikSaya ? 14 : 4),
              bottomRight: Radius.circular(b.milikSaya ? 4 : 14),
            ),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (b.terpilih)
              const Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: LabelKecil(ikon: Icons.verified_rounded, teks: 'Jawaban terpilih', warna: Warna.ok),
              ),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Flexible(
                child: Text(b.milikSaya ? 'Kamu' : b.penulis.nama,
                    overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Warna.tinta)),
              ),
              if (guru) const LencanaGuru(),
              if (!guru && b.penulis.kelas != null)
                Padding(padding: const EdgeInsets.only(left: 6), child: Text(b.penulis.kelas!, style: const TextStyle(fontSize: 11, color: Warna.redup))),
            ]),
            const SizedBox(height: 4),
            SelectableText(b.isi, style: const TextStyle(fontSize: 14, height: 1.4, color: Warna.tinta)),
            const SizedBox(height: 4),
            Text(waktuLalu(b.dibuatPada), style: const TextStyle(fontSize: 11, color: Warna.redup)),
          ]),
        ),
      ),
    );
  }
}
