import 'package:flutter/material.dart';

import '../../../core/tema.dart';
import '../galat_input.dart';
import '../widget_alat.dart';
import 'cek_jaringan_logika.dart';

class CekJaringanScreen extends StatefulWidget {
  const CekJaringanScreen({super.key});

  @override
  State<CekJaringanScreen> createState() => _CekJaringanScreenState();
}

class _CekJaringanScreenState extends State<CekJaringanScreen> {
  final _ipA = TextEditingController(text: '192.168.1.10');
  final _pA = TextEditingController(text: '24');
  final _ipB = TextEditingController(text: '192.168.2.20');
  final _pB = TextEditingController(text: '24');
  final _gw = TextEditingController(text: '192.168.1.1');
  HasilCek? _hasil;
  String? _galat;

  @override
  void dispose() {
    for (final c in [_ipA, _pA, _ipB, _pB, _gw]) {
      c.dispose();
    }
    super.dispose();
  }

  void _cek() {
    setState(() {
      try {
        _hasil = cekJaringan(ipA: _ipA.text, prefixA: _pA.text, ipB: _ipB.text, prefixB: _pB.text, gateway: _gw.text);
        _galat = null;
      } on GalatInput catch (e) {
        _hasil = null;
        _galat = e.pesan;
      }
    });
  }

  // --- satu baris PC: IP + prefix ---
  Widget _barisPc(String nama, TextEditingController ip, TextEditingController p) => Row(
    children: [
      Expanded(
        child: Medan(ip, 'IP $nama', petunjuk: '192.168.1.10', keyboard: TextInputType.number),
      ),
      const SizedBox(width: 8),
      SizedBox(width: 110, child: Medan(p, 'Prefix/mask', petunjuk: '24')),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final h = _hasil;
    return HalamanAlat(
      judul: 'Cek Satu Jaringan',
      modul: 'Modul 3',
      children: [
        Bagian(
          judul: 'Alamat PC',
          children: [
            _barisPc('PC A', _ipA, _pA),
            jarak,
            _barisPc('PC B', _ipB, _pB),
            jarak,
            Medan(_gw, 'Gateway (opsional)', petunjuk: '192.168.1.1', keyboard: TextInputType.number),
          ],
        ),
        jarak,
        TombolProses('Cek', ikon: Icons.fact_check_outlined, onTekan: _cek),
        jarak,
        if (_galat != null) KotakGalat(_galat!),
        if (h != null) ...[
          h.aman ? const KotakOk('Aman! Konfigurasi IP ini seharusnya bisa saling ping.') : const KotakGalat('Ada yang perlu dibenerin, cek daftar di bawah.'),
          jarak,
          Bagian(
            judul: 'Hasil pemeriksaan',
            children: [
              BarisNilai('Network PC A', h.netA, mono: true),
              BarisNilai('Network PC B', h.netB, mono: true),
              const Divider(),
              for (final p in h.poin)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(p.ok ? Icons.check_circle_rounded : Icons.cancel_rounded, size: 18, color: p.ok ? Warna.ok : Warna.bahaya),
                      const SizedBox(width: 8),
                      Expanded(child: Text(p.teks)),
                    ],
                  ),
                ),
            ],
          ),
          if (h.saran.isNotEmpty) ...[
            jarak,
            Bagian(
              judul: 'Saran perbaikan',
              children: [for (final s in h.saran) Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text('• $s'))],
            ),
          ],
        ],
      ],
    );
  }
}
