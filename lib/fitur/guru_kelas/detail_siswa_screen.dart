import 'package:flutter/material.dart';

import '../../core/rute.dart';
import '../../core/sesi.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../data/model/guru.dart';
import '../../data/model/pengumpulan.dart';
import 'modul_statis.dart';

/// Header token buat ambil foto, karena URL berkas butuh login.
Map<String, String> get _kepalaGambar => {'Authorization': 'Bearer ${Sesi.i.token}'};

/// Warna dan label status pengumpulan.
({String label, Color warna}) gayaStatus(String status) => switch (status) {
      'dikumpulkan' => (label: 'Dikumpulkan', warna: Warna.ok),
      'draf' => (label: 'Draf', warna: const Color(0xFFB7791F)),
      _ => (label: 'Belum', warna: Warna.bahaya),
    };

/// Detail pengumpulan satu siswa: galeri foto + daftar berkas lain.
class DetailSiswaScreen extends StatelessWidget {
  final RekapSiswa siswa;
  final ModulStatis modul;

  const DetailSiswaScreen({super.key, required this.siswa, required this.modul});

  @override
  Widget build(BuildContext context) {
    final foto = siswa.berkas.where((b) => b.gambar).toList();
    final lain = siswa.berkas.where((b) => !b.gambar).toList();
    final g = gayaStatus(siswa.status);

    return Scaffold(
      appBar: AppBar(title: Text(siswa.nama)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Modul ${modul.nomor} · ${modul.judul}', style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta)),
                const SizedBox(height: 8),
                Text('NIS: ${siswa.nis ?? '-'}', style: const TextStyle(color: Warna.redup)),
                Text('Status: ${g.label}', style: TextStyle(color: g.warna, fontWeight: FontWeight.w700)),
                if (siswa.dikumpulkanPada != null)
                  Text('Dikumpulkan: ${tanggalPendek(siswa.dikumpulkanPada)}', style: const TextStyle(color: Warna.redup)),
                Text('Nilai: ${siswa.nilai ?? 'belum dinilai'}', style: const TextStyle(color: Warna.redup)),
                const SizedBox(height: 8),
                const Text('Penilaian dilakukan di web MIKRONET.', style: TextStyle(fontSize: 12, color: Warna.redup)),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          if (siswa.berkas.isEmpty)
            const Kosong(ikon: Icons.photo_library_outlined, teks: 'Siswa ini belum mengunggah berkas.'),
          if (foto.isNotEmpty) ...[
            Text('Foto (${foto.length})', style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta)),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: foto.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8),
              itemBuilder: (_, i) => GestureDetector(
                onTap: () => buka(context, FotoPenuhScreen(foto: foto, awal: i)),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Hero(tag: 'berkas_${foto[i].id}', child: _Gambar(berkas: foto[i], fit: BoxFit.cover)),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (lain.isNotEmpty) ...[
            Text('Berkas lain (${lain.length})', style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta)),
            const SizedBox(height: 8),
            for (final b in lain)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.insert_drive_file_outlined, color: Warna.primer),
                  title: Text(b.nama.isEmpty ? 'Berkas #${b.id}' : b.nama),
                  subtitle: Text(b.mime, style: const TextStyle(fontSize: 12)),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Gambar extends StatelessWidget {
  final Berkas berkas;
  final BoxFit fit;

  const _Gambar({required this.berkas, this.fit = BoxFit.contain});

  @override
  Widget build(BuildContext context) => Image.network(
        berkas.url,
        headers: _kepalaGambar,
        fit: fit,
        loadingBuilder: (_, anak, prog) => prog == null
            ? anak
            : Container(color: Warna.permukaan2, child: const Center(child: CircularProgressIndicator(strokeWidth: 2))),
        errorBuilder: (_, _, _) => Container(
          color: Warna.permukaan2,
          child: const Center(child: Icon(Icons.broken_image_outlined, color: Warna.redup)),
        ),
      );
}

/// Foto layar penuh, bisa digeser dan di-zoom.
class FotoPenuhScreen extends StatefulWidget {
  final List<Berkas> foto;
  final int awal;

  const FotoPenuhScreen({super.key, required this.foto, this.awal = 0});

  @override
  State<FotoPenuhScreen> createState() => _FotoPenuhScreenState();
}

class _FotoPenuhScreenState extends State<FotoPenuhScreen> {
  late final _halaman = PageController(initialPage: widget.awal);
  late int _kini = widget.awal;

  @override
  void dispose() {
    _halaman.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.foto[_kini];
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text('${_kini + 1}/${widget.foto.length} · ${b.nama}', style: const TextStyle(fontSize: 14)),
      ),
      body: PageView.builder(
        controller: _halaman,
        itemCount: widget.foto.length,
        onPageChanged: (i) => setState(() => _kini = i),
        itemBuilder: (_, i) => InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          child: Center(child: Hero(tag: 'berkas_${widget.foto[i].id}', child: _Gambar(berkas: widget.foto[i]))),
        ),
      ),
    );
  }
}
