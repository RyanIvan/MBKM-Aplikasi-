import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../data/model/guru.dart';
import 'soal_logika.dart';

/// Form tambah/ubah soal. Pop(true) kalau tersimpan.
class SoalFormScreen extends StatefulWidget {
  final Soal? soal;
  final int modulNomor;

  const SoalFormScreen({super.key, this.soal, required this.modulNomor});

  @override
  State<SoalFormScreen> createState() => _SoalFormScreenState();
}

class _SoalFormScreenState extends State<SoalFormScreen> {
  late final _teks = TextEditingController(text: widget.soal?.teks ?? '');
  late final List<TextEditingController> _opsi = [
    for (final o in (widget.soal?.opsi ?? const ['', '', '', ''])) TextEditingController(text: o),
  ];
  late int? _kunci = widget.soal?.kunci;
  late String _untuk = widget.soal?.untuk ?? 'semua';
  List<String> _galat = const [];
  bool _menyimpan = false;

  bool get _ubah => widget.soal?.id != null;

  @override
  void dispose() {
    _teks.dispose();
    for (final c in _opsi) {
      c.dispose();
    }
    super.dispose();
  }

  void _tambahOpsi() {
    if (_opsi.length >= 5) return;
    setState(() => _opsi.add(TextEditingController()));
  }

  void _hapusOpsi(int i) {
    if (_opsi.length <= 2) return;
    setState(() {
      _opsi.removeAt(i).dispose();
      // geser kunci kalau baris di atasnya dihapus
      if (_kunci == i) {
        _kunci = null;
      } else if (_kunci != null && _kunci! > i) {
        _kunci = _kunci! - 1;
      }
    });
  }

  Future<void> _simpan() async {
    // validasi lokal dulu biar tidak bolak-balik ke server
    final h = periksaSoal(teks: _teks.text, opsi: [for (final c in _opsi) c.text], kunci: _kunci);
    if (!h.valid) {
      setState(() => _galat = h.galat);
      return;
    }

    final s = Soal(id: widget.soal?.id, modulNomor: widget.modulNomor, teks: _teks.text.trim(), opsi: h.opsi, kunci: _kunci!, untuk: _untuk);
    setState(() {
      _menyimpan = true;
      _galat = const [];
    });
    try {
      if (_ubah) {
        await Api.i.put('/soal/${s.id}', s.keJson());
      } else {
        await Api.i.post('/soal', s.keJson());
      }
      if (!mounted) return;
      pesan(context, _ubah ? 'Soal diperbarui.' : 'Soal ditambahkan.');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      // 422: daftar galat dari server, 409: soal/kuis terkunci
      final dariServer = e.galat['soal'];
      setState(() {
        _menyimpan = false;
        _galat = e.kode == 422 && dariServer is List ? dariServer.map((x) => x.toString()).toList() : [e.pesan];
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _menyimpan = false;
        _galat = [teksGalat(e)];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final modul = widget.modulNomor == 0 ? 'Materi umum' : 'Modul ${widget.modulNomor}';
    return Scaffold(
      appBar: AppBar(title: Text(_ubah ? 'Ubah soal' : 'Tambah soal')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(modul, style: const TextStyle(fontWeight: FontWeight.w700, color: Warna.redup)),
          const SizedBox(height: 12),
          TextField(
            controller: _teks,
            minLines: 3,
            maxLines: 8,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Teks soal', alignLabelWithHint: true, hintText: 'Minimal 5 karakter'),
          ),
          const SizedBox(height: 8),
          const Text('Pilihan jawaban (ketuk bulatan untuk kunci)', style: TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta)),
          const SizedBox(height: 8),
          RadioGroup<int>(
            groupValue: _kunci,
            onChanged: (v) => setState(() => _kunci = v),
            child: Column(children: [
              for (var i = 0; i < _opsi.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    Radio<int>(value: i),
                    Expanded(
                      child: TextField(
                        controller: _opsi[i],
                        maxLength: 300,
                        decoration: InputDecoration(
                          labelText: 'Pilihan ${hurufOpsi[i]}',
                          counterText: '',
                          suffixIcon: _kunci == i ? const Icon(Icons.check_circle_rounded, color: Warna.ok) : null,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Hapus pilihan',
                      onPressed: _opsi.length > 2 ? () => _hapusOpsi(i) : null,
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                    ),
                  ]),
                ),
            ]),
          ),
          if (_opsi.length < 5)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(onPressed: _tambahOpsi, icon: const Icon(Icons.add), label: const Text('Tambah pilihan')),
            ),
          const SizedBox(height: 12),
          const Text('Dipakai untuk', style: TextStyle(fontWeight: FontWeight.w700, color: Warna.tinta)),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'semua', label: Text('Pre & post')),
              ButtonSegment(value: 'pre', label: Text('Pretest')),
              ButtonSegment(value: 'post', label: Text('Post-test')),
            ],
            selected: {_untuk},
            onSelectionChanged: (v) => setState(() => _untuk = v.first),
          ),
          if (_galat.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Warna.bahaya.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Warna.bahaya.withValues(alpha: 0.4)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final g in _galat)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text('• $g', style: const TextStyle(color: Warna.bahaya)),
                  ),
              ]),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _menyimpan ? null : _simpan,
            icon: _menyimpan
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.save_outlined),
            label: Text(_menyimpan ? 'Menyimpan...' : 'Simpan soal'),
          ),
        ],
      ),
    );
  }
}
