import 'package:flutter/material.dart';

import '../../../core/tema.dart';
import '../galat_input.dart';
import '../widget_alat.dart';
import 'audit_ip_logika.dart';

class AuditIpScreen extends StatefulWidget {
  const AuditIpScreen({super.key});

  @override
  State<AuditIpScreen> createState() => _AuditIpScreenState();
}

class _AuditIpScreenState extends State<AuditIpScreen> {
  final _teks = TextEditingController();
  HasilAudit? _hasil;
  String? _galat;

  @override
  void dispose() {
    _teks.dispose();
    super.dispose();
  }

  void _audit() => setState(() {
    try {
      _hasil = auditIp(_teks.text);
      _galat = null;
    } on GalatInput catch (e) {
      _hasil = null;
      _galat = e.pesan;
    }
  });

  // satu temuan dengan ikon sesuai tingkat
  Widget _temuan(Temuan t) {
    final galat = t.tingkat == Tingkat.galat;
    final warna = galat ? Warna.bahaya : const Color(0xFF8A6100);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(galat ? Icons.error_rounded : Icons.warning_amber_rounded, size: 18, color: warna),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: galat ? 'Galat: ' : 'Peringatan: ',
                    style: TextStyle(fontWeight: FontWeight.w700, color: warna),
                  ),
                  TextSpan(text: t.pesan),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = _hasil;
    return HalamanAlat(
      judul: 'Audit Tabel IP',
      modul: 'Modul 10',
      children: [
        Bagian(
          judul: 'Tabel pengalamatan',
          aksi: TextButton(onPressed: () => setState(() => _teks.text = contohAudit), child: const Text('Isi contoh')),
          children: [
            const Text('Satu baris satu interface: perangkat, interface, ip/prefix', style: TextStyle(color: Warna.redup, fontSize: 12.5)),
            jarak,
            TextField(
              controller: _teks,
              maxLines: 10,
              minLines: 6,
              keyboardType: TextInputType.multiline,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
              decoration: const InputDecoration(hintText: 'R1, ether1, 10.10.10.1/30\nPC1, eth0, 192.168.10.10/24'),
            ),
          ],
        ),
        jarak,
        TombolProses('Audit', ikon: Icons.rule_rounded, onTekan: _audit),
        jarak,
        if (_galat != null) KotakGalat(_galat!),
        if (h != null) ...[
          h.lulus
              ? KotakOk('Lulus audit! ${h.entri.length} alamat diperiksa, tidak ada masalah.')
              : KotakGalat('${h.jumlahGalat} galat, ${h.jumlahPeringatan} peringatan dari ${h.entri.length} alamat yang terbaca.'),
          if (!h.lulus) ...[
            jarak,
            Bagian(judul: 'Temuan', children: [for (final t in h.temuan) _temuan(t)]),
          ],
        ],
      ],
    );
  }
}
