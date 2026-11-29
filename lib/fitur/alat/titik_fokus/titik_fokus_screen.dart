import 'package:flutter/material.dart';

import '../../../core/tema.dart';
import '../galat_input.dart';
import '../widget_alat.dart';
import 'titik_fokus_logika.dart';

class TitikFokusScreen extends StatefulWidget {
  const TitikFokusScreen({super.key});

  @override
  State<TitikFokusScreen> createState() => _TitikFokusScreenState();
}

class _TitikFokusScreenState extends State<TitikFokusScreen> {
  final _diameter = TextEditingController(text: '60');
  final _dalam = TextEditingController(text: '15');
  final _jarak = TextEditingController(text: '1');
  final _daya = TextEditingController(text: '20');
  final _gTx = TextEditingController(text: '15');
  final _gRx = TextEditingController(text: '15');
  int _channel = 6;
  HasilFokus? _fokus;
  HasilLink? _link;
  String? _galatFokus;
  String? _galatLink;

  @override
  void dispose() {
    for (final c in [_diameter, _dalam, _jarak, _daya, _gTx, _gRx]) {
      c.dispose();
    }
    super.dispose();
  }

  void _hitungFokus() => setState(() {
    try {
      _fokus = hitungFokus(_diameter.text, _dalam.text);
      _galatFokus = null;
    } on GalatInput catch (e) {
      _fokus = null;
      _galatFokus = e.pesan;
    }
  });

  void _hitungLink() => setState(() {
    try {
      _link = hitungLink(jarakKm: _jarak.text, channel: _channel, dayaDbm: _daya.text, gainTx: _gTx.text, gainRx: _gRx.text);
      _galatLink = null;
    } on GalatInput catch (e) {
      _link = null;
      _galatLink = e.pesan;
    }
  });

  Color _warna(Kategori k) => switch (k) {
    Kategori.sangatBaik || Kategori.baik => Warna.ok, // hijau
    Kategori.lemah => const Color(0xFF8A6100), // kuning gelap
    Kategori.putus => Warna.bahaya, // merah
  };

  @override
  Widget build(BuildContext context) {
    const angka = TextInputType.numberWithOptions(decimal: true, signed: true);
    final f = _fokus;
    final l = _link;
    return HalamanAlat(
      judul: 'Titik Fokus & Link Budget',
      modul: 'Modul 4',
      children: [
        Bagian(
          judul: 'Titik fokus wajan',
          children: [
            Row(
              children: [
                Expanded(child: Medan(_diameter, 'Diameter D (cm)', keyboard: angka)),
                const SizedBox(width: 8),
                Expanded(child: Medan(_dalam, 'Kedalaman d (cm)', keyboard: angka)),
              ],
            ),
            jarak,
            TombolProses('Hitung titik fokus', ikon: Icons.center_focus_strong_rounded, onTekan: _hitungFokus),
            if (_galatFokus != null) ...[jarak, KotakGalat(_galatFokus!)],
            if (f != null) ...[
              jarak,
              BarisNilai('Rumus', 'F = D² / (16 × d)', mono: true),
              BarisNilai('Titik fokus F', '${f.fokus.toStringAsFixed(1)} cm'),
              jarak,
              KotakInfo(f.posisiAdapter, ikon: Icons.usb_rounded),
            ],
          ],
        ),
        jarak,
        Bagian(
          judul: 'Perkiraan sinyal (link budget)',
          children: [
            Row(
              children: [
                Expanded(child: Medan(_jarak, 'Jarak (km)', keyboard: angka)),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _channel,
                    isDense: true,
                    isExpanded: true, // biar teks channel ga luber
                    decoration: const InputDecoration(labelText: 'Channel', isDense: true),
                    items: [for (var c = 1; c <= 14; c++) DropdownMenuItem(value: c, child: Text('$c · ${frekuensiChannel(c)} MHz'))],
                    onChanged: (v) => setState(() => _channel = v ?? _channel),
                  ),
                ),
              ],
            ),
            jarak,
            Row(
              children: [
                Expanded(child: Medan(_daya, 'Daya TX (dBm)', keyboard: angka)),
                const SizedBox(width: 8),
                Expanded(child: Medan(_gTx, 'Gain TX (dBi)', keyboard: angka)),
                const SizedBox(width: 8),
                Expanded(child: Medan(_gRx, 'Gain RX (dBi)', keyboard: angka)),
              ],
            ),
            jarak,
            TombolProses('Hitung sinyal', ikon: Icons.network_check_rounded, onTekan: _hitungLink),
            if (_galatLink != null) ...[jarak, KotakGalat(_galatLink!)],
            if (l != null) ...[
              jarak,
              BarisNilai('Frekuensi', '${l.frekuensi} MHz'),
              BarisNilai('FSPL', '${l.fspl.toStringAsFixed(2)} dB'),
              BarisNilai('Sinyal terima', '${l.sinyal.toStringAsFixed(1)} dBm'),
              jarak,
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: _warna(l.kategori).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                child: Text(
                  'Kategori: ${l.kategori.label}',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w700, color: _warna(l.kategori)),
                ),
              ),
              jarak,
              const KotakInfo(
                'FSPL = 20·log10(jarak km) + 20·log10(frekuensi MHz) + 32,44. '
                'Patokan: ≥ -65 dBm sangat baik, ≥ -75 baik, ≥ -85 lemah, di bawahnya putus.',
              ),
            ],
          ],
        ),
      ],
    );
  }
}
