import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/tema.dart';
import '../../core/ui.dart';

// Potongan UI yang dipakai semua alat.

const jarak = SizedBox(height: 12);

Future<void> salinTeks(BuildContext context, String teks) async {
  await Clipboard.setData(ClipboardData(text: teks));
  if (context.mounted) pesan(context, 'Disalin ke clipboard');
}

/// Kerangka halaman alat: AppBar judul + "Modul N", isi bisa digulir.
class HalamanAlat extends StatelessWidget {
  final String judul;
  final String? modul;
  final List<Widget> children;

  const HalamanAlat({super.key, required this.judul, this.modul, required this.children});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: JudulAlat(judul: judul, modul: modul)),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: children),
      );
}

class JudulAlat extends StatelessWidget {
  final String judul;
  final String? modul;

  const JudulAlat({super.key, required this.judul, this.modul});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(judul),
          if (modul != null)
            Text(modul!, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.white70)),
        ],
      );
}

/// Kartu berjudul.
class Bagian extends StatelessWidget {
  final String judul;
  final List<Widget> children;
  final Widget? aksi;

  const Bagian({super.key, required this.judul, required this.children, this.aksi});

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(
                child: Text(judul, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Warna.tinta)),
              ),
              ?aksi,
            ]),
            jarak,
            ...children,
          ]),
        ),
      );
}

class Medan extends StatelessWidget {
  final TextEditingController kontrol;
  final String label;
  final String? petunjuk;
  final TextInputType? keyboard;
  final int baris;

  const Medan(this.kontrol, this.label, {super.key, this.petunjuk, this.keyboard, this.baris = 1});

  @override
  Widget build(BuildContext context) => TextField(
        controller: kontrol,
        keyboardType: baris > 1 ? TextInputType.multiline : keyboard,
        maxLines: baris,
        decoration: InputDecoration(labelText: label, hintText: petunjuk, isDense: true),
      );
}

/// Blok kode gelap + tombol salin.
class BlokKode extends StatelessWidget {
  final String kode;
  final String judul;

  const BlokKode(this.kode, {super.key, this.judul = 'Perintah'});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: Warna.tinta, borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 4, 0),
            child: Row(children: [
              Expanded(
                child: Text(judul, style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
              TextButton.icon(
                onPressed: () => salinTeks(context, kode),
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('Salin'),
                style: TextButton.styleFrom(foregroundColor: Warna.aksen),
              ),
            ]),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: SelectableText(
              kode,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5, height: 1.5, color: Color(0xFFE6EDF7)),
            ),
          ),
        ]),
      );
}

class KotakGalat extends StatelessWidget {
  final String pesan;

  const KotakGalat(this.pesan, {super.key});

  @override
  Widget build(BuildContext context) => _Kotak(ikon: Icons.error_outline_rounded, warna: Warna.bahaya, teks: pesan);
}

class KotakInfo extends StatelessWidget {
  final String teks;
  final IconData ikon;

  const KotakInfo(this.teks, {super.key, this.ikon = Icons.lightbulb_outline_rounded});

  @override
  Widget build(BuildContext context) => _Kotak(ikon: ikon, warna: const Color(0xFF8A6100), teks: teks, latar: Warna.aksen);
}

class KotakOk extends StatelessWidget {
  final String teks;

  const KotakOk(this.teks, {super.key});

  @override
  Widget build(BuildContext context) => _Kotak(ikon: Icons.check_circle_outline_rounded, warna: Warna.ok, teks: teks);
}

class _Kotak extends StatelessWidget {
  final IconData ikon;
  final Color warna;
  final Color? latar;
  final String teks;

  const _Kotak({required this.ikon, required this.warna, required this.teks, this.latar});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: (latar ?? warna).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: (latar ?? warna).withValues(alpha: 0.4)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(ikon, size: 20, color: warna),
          const SizedBox(width: 10),
          Expanded(child: Text(teks, style: TextStyle(color: warna, height: 1.35))),
        ]),
      );
}

/// Baris label: nilai.
class BarisNilai extends StatelessWidget {
  final String label;
  final String nilai;
  final bool mono;

  const BarisNilai(this.label, this.nilai, {super.key, this.mono = false});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 4, child: Text(label, style: const TextStyle(color: Warna.redup, fontSize: 13))),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: SelectableText(
              nilai,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Warna.tinta,
                fontSize: 13.5,
                fontFamily: mono ? 'monospace' : null,
              ),
            ),
          ),
        ]),
      );
}

class TombolProses extends StatelessWidget {
  final String label;
  final IconData ikon;
  final VoidCallback onTekan;

  const TombolProses(this.label, {super.key, this.ikon = Icons.play_arrow_rounded, required this.onTekan});

  @override
  Widget build(BuildContext context) =>
      FilledButton.icon(onPressed: onTekan, icon: Icon(ikon), label: Text(label));
}
