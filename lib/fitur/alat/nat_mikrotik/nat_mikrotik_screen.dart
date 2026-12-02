import 'package:flutter/material.dart';

import '../galat_input.dart';
import '../widget_alat.dart';
import 'nat_mikrotik_logika.dart';

class NatMikrotikScreen extends StatefulWidget {
  const NatMikrotikScreen({super.key});

  @override
  State<NatMikrotikScreen> createState() => _NatMikrotikScreenState();
}

// hasil per bagian: skrip atau galat
class _Hasil {
  String? skrip;
  String? galat;

  void jalankan(String Function() buat) {
    try {
      skrip = buat();
      galat = null;
    } on GalatInput catch (e) {
      skrip = null;
      galat = e.pesan;
    }
  }

  List<Widget> get tampil => [
    if (galat != null) ...[jarak, KotakGalat(galat!)],
    if (skrip != null) ...[jarak, BlokKode(skrip!)],
  ];
}

class _NatMikrotikScreenState extends State<NatMikrotikScreen> {
  final _wan = TextEditingController(text: 'ether1');
  final _lan = TextEditingController(text: '192.168.10.0/24');
  final _publik = TextEditingController(text: '203.0.113.10');
  final _pPublik = TextEditingController(text: '8080');
  final _ipLokal = TextEditingController(text: '192.168.10.10');
  final _pLokal = TextEditingController(text: '80');
  final _ipTujuan = TextEditingController();
  String _proto = 'tcp';
  final _masq = _Hasil();
  final _src = _Hasil();
  final _dst = _Hasil();

  @override
  void dispose() {
    for (final c in [_wan, _lan, _publik, _pPublik, _ipLokal, _pLokal, _ipTujuan]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const angka = TextInputType.number;
    return HalamanAlat(
      judul: 'Generator NAT MikroTik',
      modul: 'Modul 8',
      children: [
        Medan(_wan, 'Interface WAN (ke ISP)', petunjuk: 'ether1'),
        jarak,
        Bagian(
          judul: '1. Masquerade',
          children: [
            const Text('Paling umum: semua klien LAN bisa internetan lewat IP WAN.'),
            jarak,
            TombolProses('Buat', onTekan: () => setState(() => _masq.jalankan(() => masquerade(_wan.text)))),
            ..._masq.tampil,
          ],
        ),
        jarak,
        Bagian(
          judul: '2. Src-NAT ke IP publik',
          children: [
            Medan(_lan, 'Jaringan lokal', petunjuk: '192.168.10.0/24'),
            jarak,
            Medan(_publik, 'IP publik statis', petunjuk: '203.0.113.10', keyboard: angka),
            jarak,
            TombolProses(
              'Buat',
              onTekan: () => setState(() => _src.jalankan(() => srcNat(srcAddress: _lan.text, outInterface: _wan.text, ipPublik: _publik.text))),
            ),
            ..._src.tampil,
          ],
        ),
        jarak,
        Bagian(
          judul: '3. Port forwarding (dst-NAT)',
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'tcp', label: Text('TCP')),
                ButtonSegment(value: 'udp', label: Text('UDP')),
              ],
              selected: {_proto},
              onSelectionChanged: (s) => setState(() => _proto = s.first),
            ),
            jarak,
            Row(
              children: [
                Expanded(child: Medan(_pPublik, 'Port publik', keyboard: angka)),
                const SizedBox(width: 8),
                Expanded(child: Medan(_pLokal, 'Port lokal', keyboard: angka)),
              ],
            ),
            jarak,
            Medan(_ipLokal, 'IP server lokal', petunjuk: '192.168.10.10', keyboard: angka),
            jarak,
            Medan(_ipTujuan, 'IP publik tujuan (opsional)', keyboard: angka),
            jarak,
            TombolProses(
              'Buat',
              onTekan: () => setState(
                () => _dst.jalankan(
                  () => dstNat(
                    protokol: _proto,
                    portPublik: _pPublik.text,
                    ipLokal: _ipLokal.text,
                    portLokal: _pLokal.text,
                    inInterface: _wan.text,
                    ipPublik: _ipTujuan.text,
                  ),
                ),
              ),
            ),
            ..._dst.tampil,
          ],
        ),
        jarak,
        const KotakInfo(
          'Cek hasilnya di IP > Firewall > NAT. Port forwarding baru bisa dites dari luar jaringan '
          '(mis. pakai HP data seluler), bukan dari LAN sendiri.',
        ),
      ],
    );
  }
}
