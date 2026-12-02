import 'package:flutter/material.dart';

import '../galat_input.dart';
import '../widget_alat.dart';
import 'konversi_ip_logika.dart';

class KonversiIpScreen extends StatefulWidget {
  const KonversiIpScreen({super.key});

  @override
  State<KonversiIpScreen> createState() => _KonversiIpScreenState();
}

class _KonversiIpScreenState extends State<KonversiIpScreen> {
  final _input = TextEditingController(text: '192.168.1.10');
  bool _keBiner = true; // arah konversi
  HasilKonversi? _hasil;
  String? _galat;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _proses() {
    setState(() {
      try {
        _hasil = _keBiner ? dariDesimal(_input.text) : dariBiner(_input.text);
        _galat = null;
      } on GalatInput catch (e) {
        _hasil = null;
        _galat = e.pesan;
      }
    });
  }

  // ganti arah, isi input pakai hasil terakhir biar enak
  void _gantiArah(bool keBiner) {
    setState(() {
      if (_hasil != null) _input.text = keBiner ? _hasil!.desimal : _hasil!.biner;
      _keBiner = keBiner;
      _galat = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final h = _hasil;
    return HalamanAlat(
      judul: 'Konversi IP',
      modul: 'Modul 1',
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('Desimal → Biner')),
            ButtonSegment(value: false, label: Text('Biner → Desimal')),
          ],
          selected: {_keBiner},
          onSelectionChanged: (s) => _gantiArah(s.first),
        ),
        jarak,
        Medan(
          _input,
          _keBiner ? 'Alamat IP (desimal)' : 'Alamat IP (biner)',
          petunjuk: _keBiner ? '192.168.1.10' : '11000000.10101000.00000001.00001010',
          keyboard: const TextInputType.numberWithOptions(decimal: true),
        ),
        jarak,
        TombolProses('Konversi', ikon: Icons.swap_horiz_rounded, onTekan: _proses),
        jarak,
        if (_galat != null) KotakGalat(_galat!),
        if (h != null) ...[
          Bagian(
            judul: 'Hasil',
            children: [
              BarisNilai('Desimal', h.desimal, mono: true),
              BarisNilai('Biner', h.biner, mono: true),
              BarisNilai('Kelas', h.kelas),
              BarisNilai('Jenis', h.jenis),
              BarisNilai('Mask default', h.maskDefault == null ? 'Tidak ada (kelas ${h.kelas})' : '${h.maskDefault} (/${h.prefixDefault})'),
            ],
          ),
          jarak,
          const KotakInfo(
            'Tiap oktet = 8 bit. Bobot bit dari kiri: 128 64 32 16 8 4 2 1. '
            'Jumlahkan bobot yang bitnya 1, itu nilai desimalnya.',
          ),
        ],
      ],
    );
  }
}
