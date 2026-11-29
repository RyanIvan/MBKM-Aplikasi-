import 'package:flutter/material.dart';

import '../../../core/tema.dart';
import '../galat_input.dart';
import '../widget_alat.dart';
import 'vlsm_logika.dart';

class _BarisInput {
  final TextEditingController nama;
  final TextEditingController host;

  _BarisInput([String n = '', String h = '']) : nama = TextEditingController(text: n), host = TextEditingController(text: h);

  void dispose() {
    nama.dispose();
    host.dispose();
  }
}

class VlsmScreen extends StatefulWidget {
  const VlsmScreen({super.key});

  @override
  State<VlsmScreen> createState() => _VlsmScreenState();
}

class _VlsmScreenState extends State<VlsmScreen> {
  final _induk = TextEditingController(text: '192.168.10.0/24');
  final _baris = [_BarisInput('Lab TKJ', '60'), _BarisInput('Ruang Guru', '25'), _BarisInput('TU', '10'), _BarisInput('Link Router', '2')];
  HasilVlsm? _hasil;
  String? _galat;

  @override
  void dispose() {
    _induk.dispose();
    for (final b in _baris) {
      b.dispose();
    }
    super.dispose();
  }

  // Jalankan perhitungan dan simpan hasil atau pesan galatnya.
  void _hitung() => setState(() {
    try {
      _hasil = hitungVlsm(_induk.text, [for (final b in _baris) Kebutuhan(b.nama.text, b.host.text)]);
      _galat = null;
    } on GalatInput catch (e) {
      _hasil = null;
      _galat = e.pesan;
    }
  });

  // Satu baris input nama ruang dan jumlah host.
  Widget _barisInput(int i) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Expanded(child: Medan(_baris[i].nama, 'Nama ruang', petunjuk: 'Lab TKJ')),
        const SizedBox(width: 8),
        SizedBox(width: 90, child: Medan(_baris[i].host, 'Host', keyboard: TextInputType.number)),
        IconButton(tooltip: 'Hapus', icon: const Icon(Icons.close, size: 18), onPressed: () => setState(() => _baris.removeAt(i).dispose())),
      ],
    ),
  );

  // Tabel hasil, bisa digeser ke samping kalau layar sempit.
  Widget _tabel(HasilVlsm h) {
    const mono = TextStyle(fontFamily: 'monospace', fontSize: 12.5);
    DataCell sel(String t, {bool m = false}) => DataCell(Text(t, style: m ? mono : null));
    return Card(
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(Warna.permukaan2),
          columnSpacing: 18,
          columns: const [
            DataColumn(label: Text('Nama')),
            DataColumn(label: Text('Butuh'), numeric: true),
            DataColumn(label: Text('Tersedia'), numeric: true),
            DataColumn(label: Text('Network')),
            DataColumn(label: Text('Mask')),
            DataColumn(label: Text('Rentang host')),
            DataColumn(label: Text('Broadcast')),
            DataColumn(label: Text('Sisa'), numeric: true),
          ],
          rows: [
            for (final b in h.baris)
              DataRow(
                cells: [
                  sel(b.nama),
                  sel('${b.hostButuh}'),
                  sel('${b.hostTersedia}'),
                  sel(b.teksNetwork, m: true),
                  sel(b.mask, m: true),
                  sel(b.rentang, m: true),
                  sel(b.teksBroadcast, m: true),
                  sel('${b.sisa}'),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = _hasil;
    return HalamanAlat(
      judul: 'Kalkulator VLSM',
      modul: 'Modul 9',
      children: [
        Bagian(
          judul: 'Network induk',
          children: [Medan(_induk, 'Network/prefix', petunjuk: '192.168.10.0/24')],
        ),
        jarak,
        Bagian(
          judul: 'Kebutuhan ruang',
          children: [
            for (var i = 0; i < _baris.length; i++) _barisInput(i),
            OutlinedButton.icon(onPressed: () => setState(() => _baris.add(_BarisInput())), icon: const Icon(Icons.add), label: const Text('Tambah ruang')),
          ],
        ),
        jarak,
        TombolProses('Hitung VLSM', ikon: Icons.calculate_outlined, onTekan: _hitung),
        jarak,
        if (_galat != null) KotakGalat(_galat!),
        if (h != null) ...[
          KotakOk('Semua muat. Terpakai ${h.terpakai} alamat, sisa ${h.sisaInduk} alamat di ${h.induk.teksNetwork}.'),
          jarak,
          _tabel(h),
          const SizedBox(height: 6),
          const Text(
            'Urutan alokasi dari kebutuhan host terbesar. Geser tabel ke samping untuk lihat semua kolom.',
            style: TextStyle(color: Warna.redup, fontSize: 12),
          ),
        ],
      ],
    );
  }
}
