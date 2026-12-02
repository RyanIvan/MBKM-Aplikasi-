import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/animasi.dart';
import '../../core/rute.dart';
import '../../core/tema.dart';
import '../../core/ui.dart';
import '../../screens/subnet_calculator_screen.dart';
import '../antena/antena_screen.dart';
import '../beranda/sampul_modul.dart';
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
import 'widget_alat.dart';

class _Item {
  final IconData ikon;
  final String nama;
  final String label;
  final String deskripsi;
  final String kunci; // kata tambahan buat pencarian
  final Widget Function() halaman;

  const _Item(this.ikon, this.nama, this.label, this.deskripsi, this.halaman, {this.kunci = ''});

  bool cocok(String q) => q.isEmpty || '$nama $label $deskripsi $kunci'.toLowerCase().contains(q);

  /// Nomor modul dari label "Modul N"; 0 = dipakai di semua modul.
  int get modul => int.tryParse(label.replaceFirst('Modul ', '')) ?? 0;
}

final _panduan = <_Item>[
  _Item(
    Icons.menu_book_rounded,
    'Cheat-sheet perintah',
    'Semua modul',
    'Perintah Cisco & MikroTik siap salin',
    () => const CheatSheetScreen(),
    kunci: 'contekan command cisco mikrotik',
  ),
  _Item(
    Icons.satellite_alt_rounded,
    'Panduan antena wajan',
    'Modul 4',
    'Langkah merakit antena wajanbolic',
    () => const AntenaScreen(),
    kunci: 'wajanbolic wifi',
  ),
];

final _alat = <_Item>[
  _Item(
    Icons.calculate_rounded,
    'Kalkulator Subnet',
    'Semua modul',
    'Network, broadcast, jumlah host, bagi subnet',
    () => const _SubnetBungkus(),
    kunci: 'subnetting prefix',
  ),
  _Item(
    Icons.swap_horiz_rounded,
    'Konversi IP',
    'Modul 1',
    'Desimal ↔ biner, kelas & jenis IP',
    () => const KonversiIpScreen(),
    kunci: 'biner kelas privat publik',
  ),
  _Item(
    Icons.lan_rounded,
    'VLAN Cisco',
    'Modul 2',
    'Generator perintah VLAN, trunk, DHCP pool',
    () => const CiscoVlanScreen(),
    kunci: 'switch router ios dhcp',
  ),
  _Item(
    Icons.fact_check_rounded,
    'Cek Satu Jaringan',
    'Modul 3',
    'Bisa ping atau tidak? Cek IP, prefix, gateway',
    () => const CekJaringanScreen(),
    kunci: 'ping gateway bentrok',
  ),
  _Item(
    Icons.wifi_tethering_rounded,
    'Titik Fokus & Sinyal',
    'Modul 4',
    'Fokus wajan, FSPL, perkiraan sinyal',
    () => const TitikFokusScreen(),
    kunci: 'antena wajan fspl dbm',
  ),
  _Item(
    Icons.account_tree_rounded,
    'VLAN MikroTik',
    'Modul 5',
    'Skrip bridge VLAN RouterOS v7',
    () => const VlanMikrotikScreen(),
    kunci: 'routeros bridge dhcp',
  ),
  _Item(Icons.speed_rounded, 'Bandwidth', 'Modul 6', 'Konversi Mbps, bagi PCQ, waktu unduh', () => const BandwidthScreen(), kunci: 'pcq queue manajemen'),
  _Item(
    Icons.alt_route_rounded,
    'Tabel Routing',
    'Modul 7',
    'Simulasi longest prefix match',
    () => const TabelRoutingScreen(),
    kunci: 'static route gateway distance',
  ),
  _Item(Icons.public_rounded, 'NAT MikroTik', 'Modul 8', 'Masquerade, src-nat, port forwarding', () => const NatMikrotikScreen(), kunci: 'firewall dst-nat'),
  _Item(Icons.grid_view_rounded, 'Kalkulator VLSM', 'Modul 9', 'Bagi network sesuai kebutuhan host', () => const VlsmScreen(), kunci: 'subnet variabel'),
  _Item(
    Icons.rule_rounded,
    'Audit Tabel IP',
    'Modul 10',
    'Cek IP dobel, tumpang tindih, salah format',
    () => const AuditIpScreen(),
    kunci: 'pengalamatan duplikat',
  ),
];

// Kalkulator Ryan tidak punya AppBar, jadi dibungkus biar ada tombol kembali.
class _SubnetBungkus extends StatelessWidget {
  const _SubnetBungkus();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kalkulator Subnet'), flexibleSpace: const LatarAppBarAlat()),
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
  int _modul = 0; // 0 = semua modul

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  bool _lolos(_Item a) => a.cocok(_q) && (_modul == 0 || a.modul == 0 || a.modul == _modul);

  @override
  Widget build(BuildContext context) {
    final panduan = _panduan.where(_lolos).toList();
    final alat = _alat.where(_lolos).toList();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _header()),
            SliverToBoxAdapter(child: _filterModul()),
            if (panduan.isEmpty && alat.isEmpty)
              SliverToBoxAdapter(
                child: Kosong(ikon: Icons.search_off_rounded, teks: 'Alat "$_q" tidak ketemu.'),
              ),
            if (panduan.isNotEmpty) ...[
              const SliverToBoxAdapter(child: _JudulBagian('Panduan offline', 'Bisa dibuka tanpa internet di lab')),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverList.separated(
                  itemCount: panduan.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => Muncul(
                    urutan: i,
                    child: TekanMengecil(child: _BannerPanduan(panduan[i], i)),
                  ),
                ),
              ),
            ],
            if (alat.isNotEmpty) ...[
              _JudulBagian('Kalkulator & generator', '${alat.length} alat hitung dan pembuat konfigurasi').sliver,
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                sliver: SliverGrid.builder(
                  itemCount: alat.length,
                  // tinggi kartu ikut skala font HP biar teks ga kepotong
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 220,
                    mainAxisExtent: 92 + 92 * MediaQuery.textScalerOf(context).scale(1),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemBuilder: (_, i) => Muncul(
                    key: ValueKey('${alat[i].nama}$_modul'),
                    urutan: i,
                    child: TekanMengecil(child: _KartuAlat(alat[i])),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _header() {
    final atas = MediaQuery.paddingOf(context).top;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        gradient: Warna.gradasiHero,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: CustomPaint(
        painter: LatarJaringan(),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, atas + 18, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Alat TKJ',
                          style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_alat.length + _panduan.length} alat praktik, semuanya jalan offline',
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(color: Warna.aksen, borderRadius: BorderRadius.circular(16)),
                    child: const Icon(Icons.handyman_rounded, color: Warna.tinta, size: 28),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _cari,
                onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
                style: const TextStyle(color: Warna.tinta),
                decoration: InputDecoration(
                  hintText: 'Cari alat, mis. VLAN atau subnet',
                  prefixIcon: const Icon(Icons.search_rounded, color: Warna.primer),
                  fillColor: Colors.white,
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Warna.aksen, width: 2),
                  ),
                  suffixIcon: _q.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(() {
                            _cari.clear();
                            _q = '';
                          }),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // chip "Semua" + Modul 1..10, saring alat yang dipakai di modul itu
  Widget _filterModul() => SizedBox(
    height: 58,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      itemCount: 11,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, n) {
        final aktif = _modul == n;
        final warna = n == 0 ? Warna.primer : GayaSampul.untuk(n).a;
        return GestureDetector(
          onTap: () => setState(() => _modul = n),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: aktif ? warna : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: aktif ? warna : Warna.garis),
              boxShadow: aktif ? [BoxShadow(color: warna.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))] : null,
            ),
            child: Text(
              n == 0 ? 'Semua' : 'Modul $n',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: aktif ? Colors.white : Warna.redup),
            ),
          ),
        );
      },
    ),
  );
}

class _JudulBagian extends StatelessWidget {
  final String teks;
  final String sub;

  const _JudulBagian(this.teks, this.sub);

  Widget get sliver => SliverToBoxAdapter(child: this);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 18, 16, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          teks,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Warna.tinta),
        ),
        const SizedBox(height: 2),
        Text(sub, style: const TextStyle(fontSize: 12, color: Warna.redup)),
      ],
    ),
  );
}

// banner panduan offline: gradasi berwarna + ikon besar
class _BannerPanduan extends StatelessWidget {
  final _Item item;
  final int urutan;

  const _BannerPanduan(this.item, this.urutan);

  @override
  Widget build(BuildContext context) {
    final g = urutan == 0 ? GayaSampul.untuk(3) : GayaSampul.untuk(4);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: g.gradasi,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: g.a.withValues(alpha: 0.3), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => buka(context, item.halaman()),
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: LatarJaringan(kerapatan: 1.2))),
              Positioned(right: -18, bottom: -22, child: Icon(item.ikon, size: 120, color: Colors.white.withValues(alpha: 0.12))),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                      child: Icon(item.ikon, color: g.a, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.nama,
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 3),
                          Text(item.deskripsi, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
                            child: Text(
                              item.label,
                              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_rounded, color: Colors.white),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// kartu alat: warna mengikuti modulnya (sama dengan sampul modul di beranda)
class _KartuAlat extends StatelessWidget {
  final _Item item;

  const _KartuAlat(this.item);

  @override
  Widget build(BuildContext context) {
    final g = item.modul == 0 ? const GayaSampul(Warna.primer, Warna.biru, Icons.calculate_rounded, [], '') : GayaSampul.untuk(item.modul);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Warna.garis.withValues(alpha: 0.7)),
        boxShadow: [BoxShadow(color: g.a.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => buka(context, item.halaman()),
          child: Stack(
            children: [
              // lingkaran warna samar di pojok kanan atas
              Positioned(
                right: -26,
                top: -26,
                child: Container(
                  width: 86,
                  height: 86,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: g.b.withValues(alpha: 0.12)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: g.gradasi,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [BoxShadow(color: g.a.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))],
                      ),
                      child: Icon(item.ikon, color: Colors.white, size: 24),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.nama,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Warna.tinta, height: 1.2),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Text(
                        item.deskripsi,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, color: Warna.redup, height: 1.3),
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: g.a.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                          child: Text(
                            item.label,
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: g.a),
                          ),
                        ),
                        const Spacer(),
                        Icon(Icons.arrow_forward_rounded, size: 16, color: g.a),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
