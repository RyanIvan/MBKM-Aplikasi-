import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../data/db_lokal.dart';
import '../../data/model/pengumpulan.dart';
import '../unggah/antrian_unggah.dart';
import '../unggah/unggah_foto.dart';
import 'pengumpulan_logika.dart';

/// Form pengumpulan hasil praktikum (langkah "lkpd" di modul).
class PengumpulanScreen extends StatefulWidget {
  const PengumpulanScreen({super.key, required this.modulId, required this.judulModul});
  final int modulId;
  final String judulModul;

  @override
  State<PengumpulanScreen> createState() => _PengumpulanScreenState();
}

class _PengumpulanScreenState extends State<PengumpulanScreen> {
  late final _logika = PengumpulanLogika(widget.modulId);
  final Map<String, TextEditingController> _isian = {}; // id butir -> isian (teks/angka/pilihan)

  Pengumpulan? _data;
  DateTime? _offline;
  ApiException? _galatApi;
  Object? _galat;
  bool _ubah = false; // ada isian yg belum disimpan
  bool _sibuk = false;
  bool _awal = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    for (final c in _isian.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _terkunci => _data?.terkirim ?? true;

  Future<void> _muat({bool diam = false}) async {
    if (!diam) {
      setState(() {
        _galat = null;
        _galatApi = null;
      });
    }
    try {
      final h = await _logika.muat();
      if (!mounted) return;
      _pasang(h.data);
      if (_awal) {
        _awal = false;
        await _pakaiDrafLokal(h.data);
      }
      if (!mounted) return;
      setState(() {
        _data = h.data;
        _offline = h.offline;
      });
      if (h.offline == null && !h.data.terkirim) AntrianUnggah.prosesSemua(); // kirim foto yg masih antre
    } catch (e) {
      if (diam || !mounted) return;
      setState(() {
        _galat = e;
        _galatApi = e is ApiException ? e : null;
      });
    }
  }

  void _pasang(Pengumpulan d) {
    for (final b in d.semuaButir) {
      if (b.jenis == 'berkas') continue;
      final c = _isian[b.id];
      if (c == null) {
        _isian[b.id] = TextEditingController(text: b.jawaban ?? '');
      } else if (!_ubah) {
        c.text = b.jawaban ?? ''; // jangan timpa ketikan yg belum disimpan
      }
    }
  }

  Future<void> _pakaiDrafLokal(Pengumpulan d) async {
    if (d.terkirim) return;
    final draf = await _logika.drafLokal();
    if (draf.isEmpty) return;
    draf.forEach((id, isi) => _isian[id]?.text = isi);
    _ubah = true;
    if (mounted) pesan(context, 'Ada isian yang belum tersimpan ke server. Tekan "Simpan draf" saat online.');
  }

  Map<String, String> get _jawaban => {
        for (final b in _data?.semuaButir ?? const <Butir>[])
          if (b.jenis != 'berkas') b.id: _isian[b.id]?.text ?? '',
      };

  /// true kalau tersimpan di server.
  Future<bool> _simpan({bool diam = false}) async {
    if (_data == null || _terkunci) return true;
    setState(() => _sibuk = true);
    try {
      final d = await _logika.simpan(_jawaban);
      _ubah = false;
      _pasang(d);
      if (mounted) setState(() => _data = d);
      if (!diam && mounted) pesan(context, 'Draf tersimpan');
      return true;
    } on ApiException catch (e) {
      if (e.offline) {
        await _logika.simpanDrafLokal(_jawaban); // simpan di HP dulu
        if (mounted) pesan(context, 'Sedang offline. Isian disimpan di HP, simpan lagi saat online.', galat: true);
      } else {
        if (mounted) pesan(context, e.pesan, galat: true);
        if (e.kode == 409) _muat(diam: true); // ternyata sudah dikirim
      }
      return false;
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _kirim() async {
    if (!await _simpan(diam: true)) return;
    final antri = (await DbLokal.i.daftarAntrian(modulId: widget.modulId)).length;
    if (!mounted) return;

    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kirim ke guru?'),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Setelah dikirim, isian dan foto tidak bisa diubah lagi.'),
          if (antri > 0) ...[
            const SizedBox(height: 10),
            Text('Masih ada $antri berkas yang menunggu sinyal dan belum ikut terkirim.', style: const TextStyle(color: Warna.bahaya)),
          ],
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Kirim')),
        ],
      ),
    );
    if (yakin != true || !mounted) return;

    setState(() => _sibuk = true);
    try {
      final d = await _logika.kirim();
      if (!mounted) return;
      setState(() => _data = d);
      pesan(context, 'Terkirim ke guru. Mantap!');
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.kode == 422) {
        _tampilKurang(e);
      } else if (e.kode == 409) {
        pesan(context, 'Pengumpulan ini sudah dikirim sebelumnya.');
        _muat(diam: true);
      } else {
        pesan(context, e.pesan, galat: true);
      }
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  void _tampilKurang(ApiException e) {
    final kurang = ((e.galat['kurang'] as List?) ?? const []).map((x) => x.toString()).toList();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Masih ada yang kosong'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.pesan),
            const SizedBox(height: 8),
            for (final k in kurang)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.close_rounded, size: 18, color: Warna.bahaya),
                  const SizedBox(width: 6),
                  Expanded(child: Text(k)),
                ]),
              ),
          ]),
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Oke, lengkapi'))],
      ),
    );
  }

  Future<void> _saatKembali() async {
    await _simpan(diam: true); // simpan otomatis
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_ubah || _terkunci,
      onPopInvokedWithResult: (sudah, _) {
        if (!sudah && !_sibuk) _saatKembali();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(widget.judulModul.isEmpty ? 'Pengumpulan' : 'Pengumpulan · ${widget.judulModul}')),
        body: _isi(),
        bottomNavigationBar: _data == null || _terkunci ? null : _tombolBawah(),
      ),
    );
  }

  Widget _isi() {
    if (_data == null) {
      if (_galatApi?.kode == 403) return Kosong(ikon: Icons.lock_outline_rounded, teks: _galatApi!.pesan); // langkah terkunci
      if (_galat != null) return Gagal(pesan: teksGalat(_galat!), cobaLagi: _muat);
      return const Memuat();
    }
    final d = _data!;
    return Column(children: [
      if (_offline != null) PitaOffline(waktu: _offline!),
      Expanded(
        child: RefreshIndicator(
          onRefresh: () => _muat(diam: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              _kartuStatus(d),
              if (d.bagian.isEmpty) const Padding(padding: EdgeInsets.only(top: 24), child: Kosong(ikon: Icons.assignment_outlined, teks: 'Form pengumpulan masih kosong.')),
              for (final bg in d.bagian) ..._bagian(bg),
            ],
          ),
        ),
      ),
    ]);
  }

  Widget _kartuStatus(Pengumpulan d) {
    final (label, warna, ikon) = switch (d.status) {
      'dikumpulkan' => ('Sudah dikumpulkan', Warna.ok, Icons.check_circle_rounded),
      'draf' => ('Draf, belum dikirim', Warna.primer, Icons.edit_note_rounded),
      _ => ('Belum dikerjakan', Warna.redup, Icons.radio_button_unchecked_rounded),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(d.judul, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Warna.tinta)),
          const SizedBox(height: 10),
          Row(children: [
            Icon(ikon, color: warna, size: 20),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                d.terkirim && d.dikumpulkanPada != null ? '$label · ${tanggalPendek(d.dikumpulkanPada)}' : label,
                style: TextStyle(color: warna, fontWeight: FontWeight.w600),
              ),
            ),
          ]),
          if (d.nilai != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Warna.aksen.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(12)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Nilai: ${d.nilai}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Warna.tinta)),
                if ((d.catatanGuru ?? '').isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('Catatan guru: ${d.catatanGuru}', style: const TextStyle(color: Warna.tinta)),
                ],
              ]),
            ),
          ],
          if ((d.petunjuk ?? '').isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.info_outline_rounded, size: 18, color: Warna.redup),
              const SizedBox(width: 6),
              Expanded(child: Text(d.petunjuk!, style: const TextStyle(color: Warna.redup, fontSize: 13))),
            ]),
          ],
        ]),
      ),
    );
  }

  List<Widget> _bagian(BagianPengumpulan bg) => [
        if (bg.judul.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 8),
            child: Text(bg.judul, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Warna.primer)),
          )
        else
          const SizedBox(height: 12),
        for (final b in bg.butir)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(child: Padding(padding: const EdgeInsets.all(14), child: _butir(b))),
          ),
      ];

  Widget _butir(Butir b) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text.rich(TextSpan(children: [
        TextSpan(text: b.label, style: const TextStyle(fontWeight: FontWeight.w600, color: Warna.tinta)),
        if (b.wajib) const TextSpan(text: ' *', style: TextStyle(color: Warna.bahaya, fontWeight: FontWeight.w700)),
      ])),
      if ((b.petunjuk ?? '').isNotEmpty) ...[
        const SizedBox(height: 4),
        Text(b.petunjuk!, style: const TextStyle(fontSize: 12, color: Warna.redup)),
      ],
      const SizedBox(height: 10),
      _masukan(b),
    ]);
  }

  Widget _masukan(Butir b) {
    if (b.jenis == 'berkas') {
      return UnggahFotoField(modulId: widget.modulId, butir: b, terkunci: _terkunci, onBerubah: () => _muat(diam: true));
    }
    final c = _isian[b.id]!;
    if (b.jenis == 'pilihan') {
      return Wrap(spacing: 8, runSpacing: 4, children: [
        for (final o in b.opsi)
          ChoiceChip(
            label: Text(o),
            selected: c.text == o,
            onSelected: _terkunci
                ? null
                : (pilih) => setState(() {
                      c.text = pilih ? o : '';
                      _ubah = true;
                    }),
          ),
      ]);
    }
    final angka = b.jenis == 'angka';
    final paragraf = b.jenis == 'paragraf';
    return TextField(
      controller: c,
      readOnly: _terkunci,
      keyboardType: angka ? const TextInputType.numberWithOptions(decimal: true) : (paragraf ? TextInputType.multiline : TextInputType.text),
      minLines: paragraf ? 3 : 1,
      maxLines: paragraf ? 8 : 1,
      decoration: InputDecoration(hintText: _terkunci ? null : (angka ? 'Isi angka' : 'Tulis jawabanmu')),
      onChanged: (_) {
        if (!_ubah) setState(() => _ubah = true); // biar PopScope tahu
      },
    );
  }

  Widget _tombolBawah() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Warna.garis))),
        child: Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _sibuk ? null : () => _simpan(),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
              icon: const Icon(Icons.save_outlined),
              label: const Text('Simpan draf'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton.icon(
              onPressed: _sibuk ? null : _kirim,
              icon: _sibuk
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send_rounded),
              label: const Text('Kirim ke guru'),
            ),
          ),
        ]),
      ),
    );
  }
}
