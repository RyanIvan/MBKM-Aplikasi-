import 'package:flutter/material.dart';

import '../../../core/tema.dart';
import '../galat_input.dart';
import '../widget_alat.dart';
import 'tabel_routing_logika.dart';

/// Simulator tabel routing (Modul 7).
class TabelRoutingScreen extends StatefulWidget {
  const TabelRoutingScreen({super.key});

  @override
  State<TabelRoutingScreen> createState() => _TabelRoutingScreenState();
}

class _TabelRoutingScreenState extends State<TabelRoutingScreen> {
  final _tabel = TabelRouting();
  final _dst = TextEditingController(text: '0.0.0.0/0');
  final _gw = TextEditingController();
  final _dist = TextEditingController(text: '1');
  final _tujuan = TextEditingController(text: '192.168.20.15');
  String? _galatTambah;
  String? _galatCari;
  HasilCari? _hasil;

  @override
  void dispose() {
    for (final c in [_dst, _gw, _dist, _tujuan]) {
      c.dispose();
    }
    super.dispose();
  }

  void _tambah() => setState(() {
    try {
      _tabel.tambah(_dst.text, _gw.text, _dist.text);
      _galatTambah = null;
      _hasil = null;
      _dst.clear();
      _gw.clear();
      _dist.text = '1';
    } on GalatInput catch (e) {
      _galatTambah = e.pesan;
    }
  });

  void _cari() => setState(() {
    try {
      _hasil = _tabel.cari(_tujuan.text);
      _galatCari = null;
    } on GalatInput catch (e) {
      _hasil = null;
      _galatCari = e.pesan;
    }
  });

  /// Ubah tabel lalu reset hasil cari yang lama.
  void _ubah(VoidCallback aksi) => setState(() {
    aksi();
    _hasil = null;
  });

  @override
  Widget build(BuildContext context) {
    final h = _hasil;
    return HalamanAlat(
      judul: 'Simulator Tabel Routing',
      modul: 'Modul 7',
      children: [
        Bagian(
          judul: 'Tambah rute',
          aksi: TextButton(onPressed: () => _ubah(_tabel.isiContoh), child: const Text('Isi contoh P7')),
          children: [
            Medan(_dst, 'Dst-address (CIDR)', petunjuk: '192.168.20.0/24'),
            jarak,
            Row(
              children: [
                Expanded(
                  child: Medan(_gw, 'Gateway', petunjuk: '10.10.10.1', keyboard: TextInputType.number),
                ),
                const SizedBox(width: 8),
                SizedBox(width: 100, child: Medan(_dist, 'Distance', keyboard: TextInputType.number)),
              ],
            ),
            jarak,
            TombolProses('Tambah rute', ikon: Icons.add, onTekan: _tambah),
            if (_galatTambah != null) ...[jarak, KotakGalat(_galatTambah!)],
          ],
        ),
        jarak,
        Bagian(
          judul: 'Tabel routing (${_tabel.rute.length})',
          aksi: _tabel.rute.isEmpty ? null : TextButton(onPressed: () => _ubah(_tabel.kosongkan), child: const Text('Kosongkan')),
          children: [
            if (_tabel.rute.isEmpty) const Text('Belum ada rute. Tambah manual atau tekan "Isi contoh P7".', style: TextStyle(color: Warna.redup)),
            for (var i = 0; i < _tabel.rute.length; i++)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                tileColor: h?.terpilih == _tabel.rute[i] ? Warna.ok.withValues(alpha: 0.1) : null,
                title: Text(
                  _tabel.rute[i].teksDst,
                  style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700),
                ),
                subtitle: Text('gateway ${_tabel.rute[i].teksGateway} · distance ${_tabel.rute[i].distance}'),
                trailing: IconButton(tooltip: 'Hapus rute', icon: const Icon(Icons.close, size: 18), onPressed: () => _ubah(() => _tabel.hapus(i))),
              ),
          ],
        ),
        jarak,
        Bagian(
          judul: 'Uji IP tujuan',
          children: [
            Medan(_tujuan, 'IP tujuan', petunjuk: '192.168.20.15', keyboard: TextInputType.number),
            jarak,
            TombolProses('Cari rute', ikon: Icons.alt_route_rounded, onTekan: _cari),
            if (_galatCari != null) ...[jarak, KotakGalat(_galatCari!)],
            if (h != null) ...[
              jarak,
              h.terpilih == null ? const KotakGalat('Tidak ada rute, paket dibuang.') : KotakOk('Rute terpilih: ${h.terpilih}'),
              jarak,
              for (final l in h.langkah) Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text(l)),
            ],
          ],
        ),
      ],
    );
  }
}
