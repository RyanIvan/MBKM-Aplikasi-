import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/api_client.dart';
import '../../core/sesi.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../data/model/pengumpulan.dart';
import 'antrian_unggah.dart';

/// Isian butir berjenis "berkas": foto dari kamera/galeri atau berkas dari penyimpanan
/// (.pkt, .rsc, PDF sesuai yang diminta butir), hapus berkas, dan antrian offline.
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

  static const _gambar = {'jpg', 'jpeg', 'png', 'webp'};
  static const _maksByte = 20 * 1024 * 1024; // sama dengan batas di web

  /// Jenis berkas yang diminta butir, dibaca dari label dan petunjuknya
  /// (mis. "File project (.pkt)", "Berkas .rsc hasil /export", "Dokumen ... (PDF)").
  Set<String> get _terima {
    final t = '${widget.butir.label} ${widget.butir.petunjuk ?? ''}'.toLowerCase();
    if (t.contains('.pkt')) return {'pkt'};
    if (t.contains('.rsc')) return {'rsc'};
    if (t.contains('pdf')) {
      final bisaGambar = RegExp(r'screenshot|tangkapan|foto|gambar').hasMatch(t);
      return bisaGambar ? {..._gambar, 'pdf'} : {'pdf'};
    }
    return _gambar;
  }

  bool get _bisaFoto => _terima.any(_gambar.contains);
  Set<String> get _terimaBerkas => _terima.difference(_gambar);

  String get _namaFormat {
    final b = _terimaBerkas.map((e) => '.$e').join(' / ');
    if (!_bisaFoto) return b;
    return b.isEmpty ? 'Foto atau screenshot (JPG/PNG)' : 'Foto/screenshot atau $b';
  }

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
    await _kirim(File(x.path), 'Foto terunggah');
  }

  /// Pilih berkas dari penyimpanan HP (Packet Tracer, export MikroTik, PDF).
  Future<void> _pilihBerkas() async {
    final terima = _terimaBerkas.isEmpty ? _terima : _terimaBerkas;
    final PlatformFile? f;
    try {
      // FileType.any: ekstensi seperti .pkt dan .rsc tidak dikenal Android, jadi disaring sendiri di bawah
      f = await FilePicker.pickFile(dialogTitle: 'Pilih berkas ${terima.map((e) => '.$e').join(' / ')}');
    } catch (e) {
      if (mounted) pesan(context, 'Penyimpanan tidak bisa dibuka: $e', galat: true);
      return;
    }
    if (f == null || !mounted) return;
    final ext = (f.extension ?? '').toLowerCase();
    if (!_terima.contains(ext)) {
      pesan(context, 'Butir ini minta berkas ${_terima.map((e) => '.$e').join(' / ')}, bukan "${f.name}".', galat: true);
      return;
    }
    final ukuran = f.lengthSync() ?? await f.length() ?? 0;
    if (ukuran > _maksByte) {
      if (mounted) pesan(context, 'Berkas lebih dari 20 MB.', galat: true);
      return;
    }
    // berkas dari penyedia konten (mis. Google Drive) belum punya jalur lokal: salin dulu dengan nama aslinya
    var jalur = f.path;
    if (jalur == null || p.basename(jalur) != f.name) {
      final tmp = await getTemporaryDirectory();
      final tujuan = File(p.join(tmp.path, 'pilih_${DateTime.now().millisecondsSinceEpoch}', f.name));
      await tujuan.parent.create(recursive: true);
      await tujuan.writeAsBytes(await f.readAsBytes());
      jalur = tujuan.path;
    }
    await _kirim(File(jalur), '${f.name} terunggah');
  }

  Future<void> _kirim(File berkas, String pesanBerhasil) async {
    setState(() => _sibuk = true);
    try {
      final j = await Api.i.unggah('/modul/${widget.modulId}/pengumpulan/berkas', namaField: 'berkas', berkas: berkas, medan: {'butir': widget.butir.id});
      _baru.add(Berkas.dariJson(Map<String, dynamic>.from(j['data'] as Map)));
      if (mounted) pesan(context, pesanBerhasil);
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
        child: Stack(
          children: [
            InteractiveViewer(child: Center(child: gambar)),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gambarServer(Berkas b, {BoxFit fit = BoxFit.cover}) => Image.network(
    b.url,
    headers: {'Authorization': 'Bearer ${Sesi.i.token}'},
    fit: fit,
    errorBuilder: (_, _, _) => const Center(child: Icon(Icons.broken_image_outlined, color: Warna.redup)),
    loadingBuilder: (_, anak, prog) =>
        prog == null ? anak : const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
  );

  IconData _ikonBerkas(String nama) {
    final n = nama.toLowerCase();
    if (n.endsWith('.pdf')) return Icons.picture_as_pdf_outlined;
    if (n.endsWith('.zip')) return Icons.folder_zip_outlined;
    if (n.endsWith('.rsc')) return Icons.router_outlined;
    if (n.endsWith('.pkt')) return Icons.lan_outlined;
    return Icons.insert_drive_file_outlined;
  }

  // Kotak Thumbnail
  Widget _kotak({required Widget isi, VoidCallback? ketuk, VoidCallback? hapus, String? label}) {
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        children: [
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
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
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
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final berkas = _berkas;
    final kunci = widget.terkunci || _sibuk;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Daftar Berkas
        if (berkas.isNotEmpty || _antri.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final b in berkas)
                _kotak(
                  isi: b.gambar
                      ? _gambarServer(b)
                      : Padding(
                          padding: const EdgeInsets.all(6),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(_ikonBerkas(b.nama), color: Warna.primer, size: 30),
                              const SizedBox(height: 4),
                              Text(b.nama, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10)),
                            ],
                          ),
                        ),
                  ketuk: b.gambar ? () => _lihat(_gambarServer(b, fit: BoxFit.contain)) : null,
                  hapus: widget.terkunci || _sibuk ? null : () => _hapus(b),
                ),
              for (final r in _antri)
                _kotak(
                  isi: _gambar.contains(p.extension(r['jalur'] as String).replaceFirst('.', '').toLowerCase())
                      ? Image.file(File(r['jalur'] as String), fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.image_outlined))
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(_ikonBerkas(r['jalur'] as String), color: Warna.primer, size: 30),
                            const SizedBox(height: 4),
                            Text(
                              '${r['nama'] ?? ''}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 10),
                            ),
                          ],
                        ),
                  ketuk: _gambar.contains(p.extension(r['jalur'] as String).replaceFirst('.', '').toLowerCase())
                      ? () => _lihat(Image.file(File(r['jalur'] as String), fit: BoxFit.contain))
                      : null,
                  hapus: widget.terkunci ? null : () => _batalAntri(r),
                  label: 'menunggu sinyal',
                ),
            ],
          )
        else
          Text(widget.terkunci ? 'Tidak ada berkas.' : 'Belum ada berkas.', style: const TextStyle(color: Warna.redup, fontSize: 13)),

        // Tombol Kamera, Galeri, dan/atau Pilih Berkas sesuai format yang diminta
        if (!widget.terkunci) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(_bisaFoto && _terimaBerkas.isEmpty ? Icons.image_outlined : Icons.description_outlined, size: 14, color: Warna.primer),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Format: $_namaFormat',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Warna.primer),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_sibuk)
            const Row(
              children: [
                SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                SizedBox(width: 10),
                Text('Memproses...', style: TextStyle(color: Warna.redup)),
              ],
            )
          else if (_penuh)
            Text('Sudah ${widget.butir.maksBerkas} berkas (maksimal). Hapus dulu kalau mau ganti.', style: const TextStyle(color: Warna.redup, fontSize: 12))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (_bisaFoto) ...[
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
                ],
                if (_terimaBerkas.isNotEmpty)
                  FilledButton.tonalIcon(
                    onPressed: kunci ? null : _pilihBerkas,
                    icon: const Icon(Icons.folder_open_rounded),
                    label: Text('Pilih berkas ${_terimaBerkas.map((e) => '.$e').join('/')}'),
                  ),
              ],
            ),
          const SizedBox(height: 4),
          Text('$_terisi / ${widget.butir.maksBerkas} berkas', style: const TextStyle(color: Warna.redup, fontSize: 11)),
        ],
      ],
    );
  }
}
