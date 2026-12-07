import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api_client.dart';
import '../../core/sesi.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../data/model/pengumpulan.dart';
import 'antrian_unggah.dart';

/// Isian butir berjenis "berkas": foto dari kamera/galeri, hapus berkas, dan antrian offline.
class UnggahFotoField extends StatefulWidget {
  const UnggahFotoField({super.key, required this.modulId, required this.butir, this.terkunci = false, required this.onBerubah});

  final int modulId;
  final Butir butir;
  final bool terkunci;
  final VoidCallback onBerubah;

  @override
  State<UnggahFotoField> createState() => _UnggahFotoFieldState();
}

class _UnggahFotoFieldState extends State<UnggahFotoField> {
  final _picker = ImagePicker();
  List<Map<String, Object?>> _antri = [];
  final List<Berkas> _baru = []; // hasil unggah yang belum muncul di data induk
  final Set<int> _terhapus = {};
  bool _sibuk = false;
  int _jumlahLama = 0;

  @override
  void initState() {
    super.initState();
    _muatAntrian();
    _jumlahLama = AntrianUnggah.jumlah.value;
    AntrianUnggah.jumlah.addListener(_antrianBerubah);
  }

  @override
  void didUpdateWidget(covariant UnggahFotoField lama) {
    super.didUpdateWidget(lama);
    // Data Induk Sudah Dimuat Ulang
    if (!identical(lama.butir, widget.butir)) {
      _baru.clear();
      _terhapus.clear();
    }
  }

  @override
  void dispose() {
    AntrianUnggah.jumlah.removeListener(_antrianBerubah);
    super.dispose();
  }

  // Antrian Berkurang = Ada Yang Terkirim, Minta Induk Muat Ulang
  void _antrianBerubah() {
    final kini = AntrianUnggah.jumlah.value;
    if (kini < _jumlahLama) {
      _muatAntrian().then((_) => widget.onBerubah());
    }
    _jumlahLama = kini;
  }

  Future<void> _muatAntrian() async {
    final r = await AntrianUnggah.daftar(modulId: widget.modulId, butir: widget.butir.id);
    if (mounted) setState(() => _antri = r);
  }

  List<Berkas> get _berkas => [
        for (final b in widget.butir.berkas)
          if (!_terhapus.contains(b.id)) b,
        for (final b in _baru)
          if (!_terhapus.contains(b.id) && !widget.butir.berkas.any((x) => x.id == b.id)) b,
      ];

  int get _terisi => _berkas.length + _antri.length;
  bool get _penuh => _terisi >= widget.butir.maksBerkas;

  Future<void> _ambil(ImageSource sumber) async {
    final XFile? x;
    try {
      x = await _picker.pickImage(source: sumber, imageQuality: 80, maxWidth: 1920);
    } catch (e) {
      if (mounted) pesan(context, 'Kamera/galeri tidak bisa dibuka: $e', galat: true);
      return;
    }
    if (x == null) return;
    final berkas = File(x.path);

    setState(() => _sibuk = true);
    try {
      final j = await Api.i.unggah('/modul/${widget.modulId}/pengumpulan/berkas',
          namaField: 'berkas', berkas: berkas, medan: {'butir': widget.butir.id});
      _baru.add(Berkas.dariJson(Map<String, dynamic>.from(j['data'] as Map)));
      if (mounted) pesan(context, 'Foto terunggah');
      widget.onBerubah();
    } on ApiException catch (e) {
      if (e.offline) {
        // Simpan Ke Antrian Offline
        await AntrianUnggah.tambah(modulId: widget.modulId, butir: widget.butir.id, berkas: berkas);
        _jumlahLama = AntrianUnggah.jumlah.value;
        await _muatAntrian();
        if (mounted) pesan(context, 'Disimpan, dikirim otomatis saat online');
      } else if (mounted) {
        pesan(context, e.pesan, galat: true);
      }
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _hapus(Berkas b) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus berkas?'),
        content: Text(b.nama),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (yakin != true) return;

    setState(() => _sibuk = true);
    try {
      await Api.i.delete('/modul/${widget.modulId}/pengumpulan/berkas/${b.id}');
      _terhapus.add(b.id);
      widget.onBerubah();
    } on ApiException catch (e) {
      if (mounted) pesan(context, e.pesan, galat: true);
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _batalAntri(Map<String, Object?> r) async {
    await AntrianUnggah.batal(r['id'] as int, r['jalur'] as String);
    _jumlahLama = AntrianUnggah.jumlah.value;
    await _muatAntrian();
  }

  // Lihat Foto Ukuran Penuh
  void _lihat(Widget gambar) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(children: [
          InteractiveViewer(child: Center(child: gambar)),
          Positioned(
            top: 4,
            right: 4,
            child: IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close, color: Colors.white)),
          ),
        ]),
      ),
    );
  }

  Widget _gambarServer(Berkas b, {BoxFit fit = BoxFit.cover}) => Image.network(
        b.url,
        headers: {'Authorization': 'Bearer ${Sesi.i.token}'},
        fit: fit,
        errorBuilder: (_, _, _) => const Center(child: Icon(Icons.broken_image_outlined, color: Warna.redup)),
        loadingBuilder: (_, anak, prog) => prog == null ? anak : const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
      );

  IconData _ikonBerkas(String nama) {
    final n = nama.toLowerCase();
    if (n.endsWith('.pdf')) return Icons.picture_as_pdf_outlined;
    if (n.endsWith('.zip')) return Icons.folder_zip_outlined;
    if (n.endsWith('.rsc')) return Icons.router_outlined;
    return Icons.insert_drive_file_outlined;
  }

  // Kotak Thumbnail
  Widget _kotak({required Widget isi, VoidCallback? ketuk, VoidCallback? hapus, String? label}) {
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(children: [
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Material(
              color: Warna.permukaan2,
              child: InkWell(onTap: ketuk, child: isi),
            ),
          ),
        ),
        if (label != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 3),
              decoration: BoxDecoration(
                color: Warna.tinta.withValues(alpha: 0.7),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
              ),
              child: Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 10)),
            ),
          ),
        if (hapus != null)
          Positioned(
            top: 2,
            right: 2,
            child: InkWell(
              onTap: hapus,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), shape: BoxShape.circle),
                child: const Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final berkas = _berkas;
    final kunci = widget.terkunci || _sibuk;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Daftar Berkas
      if (berkas.isNotEmpty || _antri.isNotEmpty)
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final b in berkas)
            _kotak(
              isi: b.gambar
                  ? _gambarServer(b)
                  : Padding(
                      padding: const EdgeInsets.all(6),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(_ikonBerkas(b.nama), color: Warna.primer, size: 30),
                        const SizedBox(height: 4),
                        Text(b.nama, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10)),
                      ]),
                    ),
              ketuk: b.gambar ? () => _lihat(_gambarServer(b, fit: BoxFit.contain)) : null,
              hapus: widget.terkunci || _sibuk ? null : () => _hapus(b),
            ),
          for (final r in _antri)
            _kotak(
              isi: Image.file(File(r['jalur'] as String), fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.image_outlined)),
              ketuk: () => _lihat(Image.file(File(r['jalur'] as String), fit: BoxFit.contain)),
              hapus: widget.terkunci ? null : () => _batalAntri(r),
              label: 'menunggu sinyal',
            ),
        ])
      else
        Text(widget.terkunci ? 'Tidak ada berkas.' : 'Belum ada foto.', style: const TextStyle(color: Warna.redup, fontSize: 13)),

      // Tombol Kamera & Galeri
      if (!widget.terkunci) ...[
        const SizedBox(height: 10),
        if (_sibuk)
          const Row(children: [
            SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 10),
            Text('Memproses...', style: TextStyle(color: Warna.redup)),
          ])
        else if (_penuh)
          Text('Sudah ${widget.butir.maksBerkas} berkas (maksimal). Hapus dulu kalau mau ganti.',
              style: const TextStyle(color: Warna.redup, fontSize: 12))
        else
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(
              onPressed: kunci ? null : () => _ambil(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Kamera'),
            ),
            OutlinedButton.icon(
              onPressed: kunci ? null : () => _ambil(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Galeri'),
            ),
          ]),
        const SizedBox(height: 4),
        Text('$_terisi / ${widget.butir.maksBerkas} berkas', style: const TextStyle(color: Warna.redup, fontSize: 11)),
      ],
    ]);
  }
}
