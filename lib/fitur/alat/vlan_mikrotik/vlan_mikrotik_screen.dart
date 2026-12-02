import 'package:flutter/material.dart';

import '../../../core/tema.dart';
import '../galat_input.dart';
import '../widget_alat.dart';
import 'vlan_mikrotik_logika.dart';

class _BarisVlan {
  final TextEditingController id;
  final TextEditingController nama;
  final TextEditingController gw;
  final TextEditingController port;

  _BarisVlan([String i = '', String n = '', String g = '', String p = ''])
    : id = TextEditingController(text: i),
      nama = TextEditingController(text: n),
      gw = TextEditingController(text: g),
      port = TextEditingController(text: p);

  List<TextEditingController> get semua => [id, nama, gw, port];

  VlanMikrotik keData() => VlanMikrotik(id: id.text, nama: nama.text, gateway: gw.text, portAccess: port.text);
}

class VlanMikrotikScreen extends StatefulWidget {
  const VlanMikrotikScreen({super.key});

  @override
  State<VlanMikrotikScreen> createState() => _VlanMikrotikScreenState();
}

class _VlanMikrotikScreenState extends State<VlanMikrotikScreen> {
  final _bridge = TextEditingController(text: 'br1');
  final _trunk = TextEditingController(text: 'ether1');
  final _dns = TextEditingController(text: '8.8.8.8');
  final _baris = [_BarisVlan('10', 'GURU', '192.168.10.1/24', 'ether2'), _BarisVlan('20', 'SISWA', '192.168.20.1/24', 'ether3,ether4')];
  bool _dhcp = true;
  String? _skrip;
  String? _galat;

  @override
  void dispose() {
    for (final c in [_bridge, _trunk, _dns, for (final b in _baris) ...b.semua]) {
      c.dispose();
    }
    super.dispose();
  }

  void _buat() => setState(() {
    try {
      _skrip = buatSkripVlan(bridge: _bridge.text, portTrunk: _trunk.text, vlan: [for (final b in _baris) b.keData()], dhcp: _dhcp, dns: _dns.text);
      _galat = null;
    } on GalatInput catch (e) {
      _skrip = null;
      _galat = e.pesan;
    }
  });

  // Kartu isian satu VLAN
  Widget _kartu(int i) {
    final b = _baris[i];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Bagian(
        judul: 'VLAN ${i + 1}',
        aksi: IconButton(
          tooltip: 'Hapus VLAN',
          icon: const Icon(Icons.delete_outline, color: Warna.bahaya),
          onPressed: () => setState(() {
            for (final c in _baris.removeAt(i).semua) {
              c.dispose();
            }
          }),
        ),
        children: [
          Row(
            children: [
              SizedBox(
                width: 90,
                child: Medan(b.id, 'ID', petunjuk: '10', keyboard: TextInputType.number),
              ),
              const SizedBox(width: 8),
              Expanded(child: Medan(b.nama, 'Nama', petunjuk: 'GURU')),
            ],
          ),
          jarak,
          Medan(b.gw, 'IP gateway/prefix', petunjuk: '192.168.10.1/24'),
          jarak,
          Medan(b.port, 'Port access (untagged)', petunjuk: 'ether2,ether3'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return HalamanAlat(
      judul: 'VLAN MikroTik',
      modul: 'Modul 5',
      children: [
        Bagian(
          judul: 'Bridge',
          children: [
            Row(
              children: [
                Expanded(child: Medan(_bridge, 'Nama bridge', petunjuk: 'br1')),
                const SizedBox(width: 8),
                Expanded(child: Medan(_trunk, 'Port trunk', petunjuk: 'ether1')),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Buat DHCP server tiap VLAN'),
              value: _dhcp,
              onChanged: (v) => setState(() => _dhcp = v),
            ),
            if (_dhcp) Medan(_dns, 'DNS server', petunjuk: '8.8.8.8'),
          ],
        ),
        jarak,
        for (var i = 0; i < _baris.length; i++) _kartu(i),
        OutlinedButton.icon(onPressed: () => setState(() => _baris.add(_BarisVlan())), icon: const Icon(Icons.add), label: const Text('Tambah VLAN')),
        jarak,
        TombolProses('Buat skrip', ikon: Icons.terminal_rounded, onTekan: _buat),
        jarak,
        if (_galat != null) KotakGalat(_galat!),
        if (_skrip != null) ...[
          BlokKode(_skrip!, judul: 'Skrip RouterOS v7'),
          jarak,
          const KotakInfo(
            'Tempel di Terminal Winbox. Baris "vlan-filtering=yes" sengaja paling akhir: '
            'kalau dinyalakan duluan, koneksi Winbox lewat port bridge bisa putus. '
            'Lebih aman remote lewat port yang tidak masuk bridge.',
          ),
        ],
      ],
    );
  }
}
