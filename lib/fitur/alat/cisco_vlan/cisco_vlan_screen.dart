import 'package:flutter/material.dart';

import '../../../core/tema.dart';
import '../galat_input.dart';
import '../widget_alat.dart';
import 'cisco_vlan_logika.dart';

class _BarisVlan {
  final id = TextEditingController();
  final nama = TextEditingController();
  final port = TextEditingController();
  final net = TextEditingController();
  final mask = TextEditingController(text: '255.255.255.0');
  final gw = TextEditingController();
  final dns = TextEditingController(text: '8.8.8.8');
  bool pakaiDhcp = false;

  _BarisVlan([String i = '', String n = '', String p = '', String jaringan = '']) {
    id.text = i;
    nama.text = n;
    port.text = p;
    if (jaringan.isNotEmpty) {
      pakaiDhcp = true;
      net.text = '$jaringan.0';
      gw.text = '$jaringan.1';
    }
  }

  List<TextEditingController> get semua => [id, nama, port, net, mask, gw, dns];

  VlanCisco keData() => VlanCisco(
    id: id.text,
    nama: nama.text,
    portAccess: port.text,
    dhcp: pakaiDhcp ? DhcpCisco(network: net.text, mask: mask.text, gateway: gw.text, dns: dns.text) : null,
  );
}

class CiscoVlanScreen extends StatefulWidget {
  const CiscoVlanScreen({super.key});

  @override
  State<CiscoVlanScreen> createState() => _CiscoVlanScreenState();
}

class _CiscoVlanScreenState extends State<CiscoVlanScreen> {
  final _baris = [_BarisVlan('10', 'GURU', 'fa0/1-5', '192.168.10'), _BarisVlan('20', 'SISWA', 'fa0/6-10', '192.168.20')];
  final _trunk = TextEditingController(text: 'g0/1');
  final _ifRouter = TextEditingController(text: 'g0/0');
  HasilCisco? _hasil;
  String? _galat;

  @override
  void dispose() {
    for (final b in _baris) {
      for (final c in b.semua) {
        c.dispose();
      }
    }
    _trunk.dispose();
    _ifRouter.dispose();
    super.dispose();
  }

  void _buat() {
    setState(() {
      try {
        _hasil = buatKonfigCisco(vlan: [for (final b in _baris) b.keData()], portTrunk: _trunk.text, interfaceRouter: _ifRouter.text);
        _galat = null;
      } on GalatInput catch (e) {
        _hasil = null;
        _galat = e.pesan;
      }
    });
  }

  Widget _kartuVlan(int i) {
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
          Medan(b.port, 'Port access', petunjuk: 'fa0/1-5, fa0/10'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('DHCP pool di router'),
            value: b.pakaiDhcp,
            onChanged: (v) => setState(() => b.pakaiDhcp = v),
          ),
          if (b.pakaiDhcp) ...[
            Row(
              children: [
                Expanded(child: Medan(b.net, 'Network', petunjuk: '192.168.10.0')),
                const SizedBox(width: 8),
                Expanded(child: Medan(b.mask, 'Mask', petunjuk: '255.255.255.0')),
              ],
            ),
            jarak,
            Row(
              children: [
                Expanded(child: Medan(b.gw, 'Gateway', petunjuk: '192.168.10.1')),
                const SizedBox(width: 8),
                Expanded(child: Medan(b.dns, 'DNS (opsional)', petunjuk: '8.8.8.8')),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = _hasil;
    return HalamanAlat(
      judul: 'Generator VLAN Cisco',
      modul: 'Modul 2',
      children: [
        for (var i = 0; i < _baris.length; i++) _kartuVlan(i),
        OutlinedButton.icon(onPressed: () => setState(() => _baris.add(_BarisVlan())), icon: const Icon(Icons.add), label: const Text('Tambah VLAN')),
        jarak,
        Bagian(
          judul: 'Port lain',
          children: [
            Medan(_trunk, 'Port trunk switch (opsional)', petunjuk: 'g0/1'),
            jarak,
            Medan(_ifRouter, 'Interface router ke switch (opsional)', petunjuk: 'g0/0'),
          ],
        ),
        jarak,
        TombolProses('Buat perintah', ikon: Icons.terminal_rounded, onTekan: _buat),
        jarak,
        if (_galat != null) KotakGalat(_galat!),
        if (h != null) ...[
          BlokKode(h.sw, judul: 'Switch'),
          if (h.router != null) ...[jarak, BlokKode(h.router!, judul: 'Router')],
          jarak,
          const KotakInfo(
            'Ketik perintah dari mode user (Switch>). Kalau pakai Packet Tracer, '
            'tempel di tab CLI. Cek hasilnya dengan "show vlan brief" dan "show ip dhcp binding".',
          ),
        ],
      ],
    );
  }
}
