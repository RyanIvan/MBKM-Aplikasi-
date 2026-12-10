import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/sesi.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../data/model/modul.dart';
import 'diskusi_layanan.dart';

/// Halaman menulis pertanyaan baru. Kalau berhasil, halaman ditutup dengan membawa Topik baru.
class TulisTopikScreen extends StatefulWidget {
  const TulisTopikScreen({super.key, required this.ruang, this.modulAwal});

  final List<RuangDiskusi> ruang;
  final int? modulAwal;

  @override
  State<TulisTopikScreen> createState() => _TulisTopikScreenState();
}

class _TulisTopikScreenState extends State<TulisTopikScreen> {
  final _form = GlobalKey<FormState>();
  final _judul = TextEditingController();
  final _isi = TextEditingController();

  late String _ruang = widget.ruang.first.id;
  int? _modulId;
  List<Modul> _modul = [];
  bool _mengirim = false;
  Map<String, dynamic> _galatServer = {};

  @override
  void initState() {
    super.initState();
    _modulId = widget.modulAwal;
    // guru ditolak 403 di GET /modul, jadi pilihan modul cuma untuk siswa
    if (!Sesi.i.guru) _muatModul();
  }

  @override
  void dispose() {
    _judul.dispose();
    _isi.dispose();
    super.dispose();
  }

  // Mengambil daftar modul terbit; kalau gagal pilihan modul cukup disembunyikan.
  Future<void> _muatModul() async {
    try {
      final m = await DiskusiLayanan.modulTerbit();
      if (mounted) setState(() => _modul = m);
    } catch (_) {}
  }

  // Memeriksa panjang isian minimal 5 huruf seperti aturan server.
  String? _cekPanjang(String? v, String nama) {
    if ((v ?? '').trim().length < 5) return '$nama minimal 5 huruf';
    return null;
  }

  // Mengirim topik ke server lalu menutup halaman dengan topik yang baru dibuat.
  Future<void> _kirim() async {
    setState(() => _galatServer = {});
    if (!_form.currentState!.validate()) return;
    setState(() => _mengirim = true);
    try {
      final t = await DiskusiLayanan.buat(judul: _judul.text, isi: _isi.text, ruang: _ruang, modulId: _modulId);
      if (mounted) Navigator.pop(context, t);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.kode == 422) {
        setState(() => _galatServer = e.galat);
        _form.currentState!.validate();
      }
      pesan(context, e.pesan, galat: true); // termasuk 429 terlalu sering
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tanya di diskusi')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(
            controller: _judul,
            maxLength: 160,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Judul pertanyaan', hintText: 'Contoh: Kenapa ping ke gateway RTO?'),
            validator: (v) => _cekPanjang(v, 'Judul') ?? _galatServer['judul']?.toString(),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _isi,
            minLines: 5,
            maxLines: 12,
            maxLength: 3000,
            keyboardType: TextInputType.multiline,
            decoration: const InputDecoration(
              labelText: 'Ceritakan masalahnya',
              hintText: 'Sudah coba apa saja? Pesan galatnya apa?',
              alignLabelWithHint: true,
            ),
            validator: (v) => _cekPanjang(v, 'Isi') ?? _galatServer['isi']?.toString(),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _ruang,
            decoration: const InputDecoration(labelText: 'Siapa yang bisa lihat'),
            items: [for (final r in widget.ruang) DropdownMenuItem(value: r.id, child: Text(r.nama))],
            onChanged: (v) => setState(() => _ruang = v ?? _ruang),
            validator: (_) => _galatServer['ruang']?.toString(),
          ),
          if (_modul.isNotEmpty) ...[
            const SizedBox(height: 16),
            DropdownButtonFormField<int?>(
              initialValue: _modulId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Tentang modul (opsional)'),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('Tidak terkait modul')),
                for (final m in _modul)
                  DropdownMenuItem<int?>(value: m.id, child: Text('Modul ${m.nomor} · ${m.judul}', overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => _modulId = v),
              validator: (_) => _galatServer['modul_id']?.toString(),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _mengirim ? null : _kirim,
            icon: _mengirim
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.send_rounded),
            label: const Text('Kirim pertanyaan'),
          ),
          const SizedBox(height: 10),
          const Text(
            'Tulis dengan sopan ya. Guru dan teman bisa membalas, dan kamu dapat notifikasi kalau ada jawaban.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Warna.redup, fontSize: 12),
          ),
        ]),
      ),
    );
  }
}
