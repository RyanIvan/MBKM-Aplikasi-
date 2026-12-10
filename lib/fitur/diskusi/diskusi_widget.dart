import 'package:flutter/material.dart';

import '../../core/tema.dart';
import '../../core/ui.dart';

/// Mengubah "2026-12-10 19:05:00" jadi "5 mnt lalu", "3 jam lalu", dst; lebih dari seminggu pakai tanggal.
String waktuLalu(String s) {
  final t = DateTime.tryParse(s);
  if (t == null) return tanggalPendek(s);
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'baru saja';
  if (d.inMinutes < 60) return '${d.inMinutes} mnt lalu';
  if (d.inHours < 24) return '${d.inHours} jam lalu';
  if (d.inDays < 7) return '${d.inDays} hari lalu';
  return tanggalPendek(s);
}

/// Lencana kecil "Guru" di samping nama penulis.
class LencanaGuru extends StatelessWidget {
  const LencanaGuru({super.key});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(left: 6),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(color: Warna.primer, borderRadius: BorderRadius.circular(6)),
        child: const Text('Guru', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
      );
}

/// Label kecil berikon, mis. "Modul 3" atau "12 balasan".
class LabelKecil extends StatelessWidget {
  const LabelKecil({super.key, required this.ikon, required this.teks, this.warna = Warna.redup});

  final IconData ikon;
  final String teks;
  final Color warna;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(ikon, size: 14, color: warna),
        const SizedBox(width: 3),
        Text(teks, style: TextStyle(fontSize: 12, color: warna)),
      ]);
}
