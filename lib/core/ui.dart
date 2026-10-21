import 'package:flutter/material.dart';

import 'api_client.dart';
import 'tema.dart';

/// Potongan tampilan yang dipakai banyak halaman.

void pesan(BuildContext context, String teks, {bool galat = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(teks), backgroundColor: galat ? Warna.bahaya : Warna.tinta, behavior: SnackBarBehavior.floating));
}

String teksGalat(Object e) => e is ApiException ? e.pesan : 'Terjadi kesalahan: $e';

class Memuat extends StatelessWidget {
  const Memuat({super.key});

  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator());
}

/// Tampilan saat gagal memuat, dengan tombol coba lagi.
class Gagal extends StatelessWidget {
  final String pesan;
  final VoidCallback? cobaLagi;

  const Gagal({super.key, required this.pesan, this.cobaLagi});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.wifi_off_rounded, size: 48, color: Warna.redup),
            const SizedBox(height: 12),
            Text(pesan, textAlign: TextAlign.center, style: const TextStyle(color: Warna.redup)),
            if (cobaLagi != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(onPressed: cobaLagi, icon: const Icon(Icons.refresh), label: const Text('Coba lagi')),
            ],
          ]),
        ),
      );
}

/// Tampilan daftar kosong.
class Kosong extends StatelessWidget {
  final IconData ikon;
  final String teks;

  const Kosong({super.key, required this.ikon, required this.teks});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(ikon, size: 48, color: Warna.garis),
            const SizedBox(height: 12),
            Text(teks, textAlign: TextAlign.center, style: const TextStyle(color: Warna.redup)),
          ]),
        ),
      );
}

/// Pita kecil "Mode offline · data terakhir HH:MM".
class PitaOffline extends StatelessWidget {
  final DateTime waktu;

  const PitaOffline({super.key, required this.waktu});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: Warna.aksen.withValues(alpha: 0.25),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Text(
          'Mode offline · data terakhir ${waktu.day}/${waktu.month} ${waktu.hour.toString().padLeft(2, '0')}:${waktu.minute.toString().padLeft(2, '0')}',
          style: const TextStyle(fontSize: 12, color: Warna.tinta),
        ),
      );
}

/// "2026-12-10 19:05:00" -> "10/12 19:05"
String tanggalPendek(String? s) {
  if (s == null || s.length < 16) return s ?? '';
  return '${s.substring(8, 10)}/${s.substring(5, 7)} ${s.substring(11, 16)}';
}
