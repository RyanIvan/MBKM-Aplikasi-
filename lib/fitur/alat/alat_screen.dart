import 'package:flutter/material.dart';

import '../../core/rute.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../screens/subnet_calculator_screen.dart';
import '../antena/antena_screen.dart';
import '../cheatsheet/cheatsheet_screen.dart';
import 'audit_ip/audit_ip_screen.dart';
import 'bandwidth/bandwidth_screen.dart';
import 'cek_jaringan/cek_jaringan_screen.dart';
import 'cisco_vlan/cisco_vlan_screen.dart';
import 'konversi_ip/konversi_ip_screen.dart';
import 'nat_mikrotik/nat_mikrotik_screen.dart';
import 'tabel_routing/tabel_routing_screen.dart';
import 'titik_fokus/titik_fokus_screen.dart';
import 'vlan_mikrotik/vlan_mikrotik_screen.dart';
import 'vlsm/vlsm_screen.dart';

class _Item {
  final IconData ikon;
  final String nama;
  final String label;
  final String deskripsi;
  final String kunci; // kata tambahan buat pencarian
  final Widget Function() halaman;

  const _Item(this.ikon, this.nama, this.label, this.deskripsi, this.halaman, {this.kunci = ''});

  bool cocok(String q) => q.isEmpty || '$nama $label $deskripsi $kunci'.toLowerCase().contains(q);
}

final _panduan = <_Item>[
  _Item(Icons.menu_book_rounded, 'Cheat-sheet perintah', 'Semua modul', 'Perintah Cisco & MikroTik siap salin',
      () => const CheatSheetScreen(), kunci: 'contekan command cisco mikrotik'),
  _Item(Icons.satellite_alt_rounded, 'Panduan antena wajan', 'Modul 4', 'Langkah merakit antena wajanbolic',
      () => const AntenaScreen(), kunci: 'wajanbolic wifi'),
];

final _alat = <_Item>[
  _Item(Icons.calculate_rounded, 'Kalkulator Subnet', 'Semua modul', 'Network, broadcast, jumlah host, bagi subnet',
      () => const _SubnetBungkus(), kunci: 'subnetting prefix'),
  _Item(Icons.swap_horiz_rounded, 'Konversi IP', 'Modul 1', 'Desimal ↔ biner, kelas & jenis IP',
      () => const KonversiIpScreen(), kunci: 'biner kelas privat publik'),
  _Item(Icons.lan_rounded, 'VLAN Cisco', 'Modul 2', 'Generator perintah VLAN, trunk, DHCP pool',
      () => const CiscoVlanScreen(), kunci: 'switch router ios dhcp'),
  _Item(Icons.fact_check_rounded, 'Cek Satu Jaringan', 'Modul 3', 'Bisa ping atau tidak? Cek IP, prefix, gateway',
      () => const CekJaringanScreen(), kunci: 'ping gateway bentrok'),
  _Item(Icons.wifi_tethering_rounded, 'Titik Fokus & Sinyal', 'Modul 4', 'Fokus wajan, FSPL, perkiraan sinyal',
      () => const TitikFokusScreen(), kunci: 'antena wajan fspl dbm'),
  _Item(Icons.account_tree_rounded, 'VLAN MikroTik', 'Modul 5', 'Skrip bridge VLAN RouterOS v7',
      () => const VlanMikrotikScreen(), kunci: 'routeros bridge dhcp'),
  _Item(Icons.speed_rounded, 'Bandwidth', 'Modul 6', 'Konversi Mbps, bagi PCQ, waktu unduh',
      () => const BandwidthScreen(), kunci: 'pcq queue manajemen'),
  _Item(Icons.alt_route_rounded, 'Tabel Routing', 'Modul 7', 'Simulasi longest prefix match',
      () => const TabelRoutingScreen(), kunci: 'static route gateway distance'),
  _Item(Icons.public_rounded, 'NAT MikroTik', 'Modul 8', 'Masquerade, src-nat, port forwarding',
      () => const NatMikrotikScreen(), kunci: 'firewall dst-nat'),
  _Item(Icons.grid_view_rounded, 'Kalkulator VLSM', 'Modul 9', 'Bagi network sesuai kebutuhan host',
      () => const VlsmScreen(), kunci: 'subnet variabel'),
  _Item(Icons.rule_rounded, 'Audit Tabel IP', 'Modul 10', 'Cek IP dobel, tumpang tindih, salah format',
      () => const AuditIpScreen(), kunci: 'pengalamatan duplikat'),
];

// Kalkulator Ryan tidak punya AppBar, jadi dibungkus biar ada tombol kembali.
class _SubnetBungkus extends StatelessWidget {
  const _SubnetBungkus();

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Kalkulator Subnet')),
        body: const SubnetCalculatorScreen(),
      );
}

class AlatScreen extends StatefulWidget {
  const AlatScreen({super.key});

  @override
  State<AlatScreen> createState() => _AlatScreenState();
}

class _AlatScreenState extends State<AlatScreen> {
  final _cari = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final panduan = _panduan.where((a) => a.cocok(_q)).toList();
    final alat = _alat.where((a) => a.cocok(_q)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Alat TKJ')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 32), children: [
        TextField(
          controller: _cari,
          onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
          decoration: InputDecoration(
            hintText: 'Cari alat, mis. VLAN atau subnet',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _q.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () => setState(() {
                      _cari.clear();
                      _q = '';
                    }),
                  ),
          ),
        ),
        if (panduan.isEmpty && alat.isEmpty) Kosong(ikon: Icons.search_off_rounded, teks: 'Alat "$_q" tidak ketemu.'),
        if (panduan.isNotEmpty) ...[
          const _JudulBagian('Panduan offline'),
          for (final p in panduan)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: _Ikon(p.ikon),
                  title: Text(p.nama, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${p.label} · ${p.deskripsi}', maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => buka(context, p.halaman()),
                ),
              ),
            ),
        ],
        if (alat.isNotEmpty) ...[
          const _JudulBagian('Kalkulator & generator'),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: alat.length,
            // tinggi kartu ikut skala font HP biar teks ga kepotong
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 220,
              mainAxisExtent: 80 + 96 * MediaQuery.textScalerOf(context).scale(1),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemBuilder: (_, i) => _KartuAlat(alat[i]),
          ),
        ],
      ]),
    );
  }
}

class _JudulBagian extends StatelessWidget {
  final String teks;

  const _JudulBagian(this.teks);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 20, 0, 10),
        child: Text(teks, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Warna.tinta)),
      );
}

class _Ikon extends StatelessWidget {
  final IconData ikon;

  const _Ikon(this.ikon);

  @override
  Widget build(BuildContext context) => Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: Warna.permukaan2, borderRadius: BorderRadius.circular(10)),
        child: Icon(ikon, color: Warna.primer),
      );
}

class _KartuAlat extends StatelessWidget {
  final _Item item;

  const _KartuAlat(this.item);

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => buka(context, item.halaman()),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _Ikon(item.ikon),
              const SizedBox(height: 8),
              Text(item.nama,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Warna.tinta)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Warna.aksen.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(item.label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Warna.tinta)),
              ),
              const SizedBox(height: 4),
              Text(item.deskripsi,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Warna.redup)),
            ]),
          ),
        ),
      );
}
