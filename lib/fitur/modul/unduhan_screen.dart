import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/rute.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import 'pdf_screen.dart';
import 'unduhan_layanan.dart';

/// Tab "Unduhan": daftar PDF yang sudah disimpan di HP.
/// Muat ulang otomatis tiap ada unduhan baru/dihapus ([UnduhanLayanan.perubahan]).
class UnduhanScreen extends StatefulWidget {
  const UnduhanScreen({super.key});

  @override
  State<UnduhanScreen> createState() => _UnduhanScreenState();
}

class _UnduhanScreenState extends State<UnduhanScreen> {
  final _layanan = const UnduhanLayanan();

  List<BerkasUnduhan>? _daftar;
  String? _galat;

  @override
  void initState() {
    super.initState();
    UnduhanLayanan.perubahan.addListener(_muat);
    _muat();
  }

  @override
  void dispose() {
    UnduhanLayanan.perubahan.removeListener(_muat);
    super.dispose();
  }

  Future<void> _muat() async {
    try {
      final d = await _layanan.daftar();
      if (mounted) {
        setState(() {
          _daftar = d;
          _galat = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _galat = teksGalat(e));
    }
  }

  Future<void> _buka(BerkasUnduhan b) async {
    if (!await File(b.jalur).exists()) {
      if (!mounted) return;
      pesan(context, 'Berkas sudah tidak ada di HP. Unduh ulang dari halaman modul.', galat: true);
      await _layanan.hapus(b.id);
      return;
    }
    if (!mounted) return;
    buka(context, PdfScreen(judul: 'Modul ${b.modulNomor} · ${b.namaJenis}', jalurBerkas: b.jalur, modulId: b.modulId, jenis: b.jenis));
  }

  Future<bool> _yakinHapus(BerkasUnduhan b) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus unduhan?'),
        content: Text('${b.namaJenis} Modul ${b.modulNomor} akan dihapus dari HP. Kamu bisa mengunduhnya lagi nanti.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus')),
        ],
      ),
    );
    return ya ?? false;
  }

  Future<void> _hapus(BerkasUnduhan b) async {
    try {
      await _layanan.hapus(b.id);
      if (mounted) pesan(context, '${b.namaJenis} Modul ${b.modulNomor} dihapus.');
    } catch (e) {
      if (mounted) pesan(context, teksGalat(e), galat: true);
      _muat();
    }
  }

  String _tanggal(DateTime t) => '${t.day}/${t.month}/${t.year} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Unduhan'),
        actions: [IconButton(tooltip: 'Segarkan', onPressed: _muat, icon: const Icon(Icons.refresh_rounded))],
      ),
      body: _badan(),
    );
  }

  Widget _badan() {
    final d = _daftar;
    if (d == null && _galat == null) return const Memuat();
    if (d == null) return Gagal(pesan: _galat!, cobaLagi: _muat);
    if (d.isEmpty) {
      return RefreshIndicator(
        onRefresh: _muat,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 80),
            Kosong(
              ikon: Icons.download_for_offline_outlined,
              teks: 'Belum ada PDF yang diunduh.\nBuka modul, pilih langkah Materi, lalu ketuk "Unduh offline".',
            ),
          ],
        ),
      );
    }
    final total = d.fold<int>(0, (a, b) => a + b.ukuran);
    return RefreshIndicator(
      onRefresh: _muat,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Warna.permukaan2,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.sd_storage_rounded, color: Warna.primer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${d.length} berkas · ${UnduhanLayanan.ukuranTeks(total)} dipakai',
                      style: const TextStyle(fontWeight: FontWeight.w600, color: Warna.tinta),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Text('Geser ke kiri untuk menghapus.', style: TextStyle(fontSize: 12, color: Warna.redup)),
          const SizedBox(height: 10),
          for (final b in d)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Dismissible(
                key: ValueKey(b.id),
                direction: DismissDirection.endToStart,
                confirmDismiss: (_) => _yakinHapus(b),
                onDismissed: (_) {
                  setState(() => _daftar = d.where((x) => x.id != b.id).toList());
                  _hapus(b);
                },
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  decoration: BoxDecoration(color: Warna.bahaya, borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.delete_rounded, color: Colors.white),
                ),
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    onTap: () => _buka(b),
                    leading: CircleAvatar(
                      backgroundColor: Warna.permukaan2,
                      child: Icon(b.jenis == 'bacaan' ? Icons.menu_book_rounded : Icons.slideshow_rounded, color: Warna.primer),
                    ),
                    title: Text('Modul ${b.modulNomor} · ${b.namaJenis}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Text('${b.judul}\n${UnduhanLayanan.ukuranTeks(b.ukuran)} · ${_tanggal(b.diunduh)}', style: const TextStyle(fontSize: 12)),
                    isThreeLine: true,
                    trailing: IconButton(
                      tooltip: 'Hapus',
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () async {
                        if (await _yakinHapus(b)) _hapus(b);
                      },
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
