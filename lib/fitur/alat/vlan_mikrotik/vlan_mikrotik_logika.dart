import '../galat_input.dart';
import '../ipv4.dart';

class VlanMikrotik {
  final String id;
  final String nama;
  final String gateway; // Format 192.168.10.1/24
  final String portAccess; // Format ether2,ether3

  const VlanMikrotik({required this.id, required this.nama, required this.gateway, this.portAccess = ''});
}

final _polaNama = RegExp(r'^[A-Za-z][\w\-]*$');

// Pecah daftar port "ether2, ether3" jadi list
List<String> pecahPort(String teks, String nama) {
  final daftar = teks.split(RegExp(r'[,\s]+')).where((p) => p.isNotEmpty).toList();
  for (final p in daftar) {
    if (!_polaNama.hasMatch(p)) throw GalatInput('Port "$p" di $nama tidak valid. Contoh: ether2');
  }
  return daftar;
}

// Rentang pool DHCP, gateway dilewati
String rentangPool(int gw, int prefix) {
  final awal = network(gw, prefix) + 1;
  final akhir = broadcast(gw, prefix) - 1;
  String r(int a, int b) => a == b ? keString(a) : '${keString(a)}-${keString(b)}';
  final bagian = <String>[
    if (gw > awal) r(awal, gw - 1),
    if (gw < akhir) r(gw + 1, akhir),
  ];
  return bagian.join(',');
}

String _kutip(String s) => s.contains(' ') ? '"$s"' : s;

String buatSkripVlan({
  required String bridge,
  required String portTrunk,
  required List<VlanMikrotik> vlan,
  bool dhcp = false,
  String dns = '8.8.8.8',
}) {
  final br = bridge.trim();
  if (br.isEmpty) throw const GalatInput('Nama bridge belum diisi, contoh br1.');
  if (!_polaNama.hasMatch(br)) throw const GalatInput('Nama bridge cuma boleh huruf, angka, - dan _, contoh br1.');
  final trunk = pecahPort(portTrunk, 'port trunk');
  if (trunk.isEmpty) throw const GalatInput('Isi minimal satu port trunk (ke switch/router lain), contoh ether1.');
  if (vlan.isEmpty) throw const GalatInput('Tambahkan minimal satu VLAN.');
  final ipDns = dhcp ? wajibIp(dns, 'DNS') : 0;

  // Port yang sudah dipakai, biar tidak dobel
  final dipakai = <String, String>{for (final t in trunk) t: 'trunk'};
  final idDipakai = <int>{};
  final jaringan = <Cidr>[];

  final port = <String>[];
  final bvlan = <String>[];
  final ifvlan = <String>[];
  final alamat = <String>[];
  final dhcpBaris = <String>[];

  for (var i = 0; i < vlan.length; i++) {
    final v = vlan[i];
    final id = bacaBulat(v.id, 'ID VLAN baris ${i + 1}');
    if (id < 2 || id > 4094) throw GalatInput('ID VLAN baris ${i + 1} harus 2–4094.');
    if (!idDipakai.add(id)) throw GalatInput('VLAN $id ditulis dua kali.');

    final gw = wajibCidr(v.gateway, 'IP gateway VLAN $id');
    if (gw.prefix < 8 || gw.prefix > 30) throw GalatInput('Prefix VLAN $id pakai /8 sampai /30.');
    if (alamatKhusus(gw.ip, gw.prefix)) {
      throw GalatInput('IP gateway VLAN $id tidak boleh alamat network/broadcast. Contoh: ${keString(gw.net + 1)}/${gw.prefix}');
    }
    for (final j in jaringan) {
      if (j.tumpang(gw)) throw GalatInput('Jaringan VLAN $id (${gw.teksNetwork}) bentrok dengan ${j.teksNetwork}.');
    }
    jaringan.add(gw);

    final akses = pecahPort(v.portAccess, 'VLAN $id');
    for (final p in akses) {
      final lama = dipakai[p];
      if (lama != null) throw GalatInput('Port $p sudah dipakai di $lama, satu port cuma boleh satu peran.');
      dipakai[p] = 'VLAN $id';
      port.add('/interface bridge port add bridge=$br interface=$p pvid=$id');
    }

    final nama = v.nama.trim();
    final komentar = nama.isEmpty ? '' : ' comment=${_kutip(nama)}';
    final iface = 'vlan$id';
    bvlan.add('/interface bridge vlan add bridge=$br tagged=${[br, ...trunk].join(',')}'
        '${akses.isEmpty ? '' : ' untagged=${akses.join(',')}'} vlan-ids=$id');
    ifvlan.add('/interface vlan add interface=$br name=$iface vlan-id=$id$komentar');
    alamat.add('/ip address add address=$gw interface=$iface');

    if (dhcp) {
      final pool = 'pool-$iface';
      dhcpBaris.addAll([
        '/ip pool add name=$pool ranges=${rentangPool(gw.ip, gw.prefix)}',
        '/ip dhcp-server add name=dhcp-$iface interface=$iface address-pool=$pool disabled=no',
        '/ip dhcp-server network add address=${gw.teksNetwork} gateway=${keString(gw.ip)} dns-server=${keString(ipDns)}',
      ]);
    }
  }

  // Urutan penting: filtering dinyalakan paling akhir
  return [
    '/interface bridge add name=$br vlan-filtering=no',
    for (final t in trunk) '/interface bridge port add bridge=$br interface=$t',
    ...port,
    ...bvlan,
    ...ifvlan,
    ...alamat,
    ...dhcpBaris,
    '# aktifkan paling akhir, kalau duluan bisa terkunci dari router',
    '/interface bridge set $br vlan-filtering=yes',
  ].join('\n');
}
