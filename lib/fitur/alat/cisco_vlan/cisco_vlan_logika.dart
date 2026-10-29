import '../galat_input.dart';
import '../ipv4.dart';

class DhcpCisco {
  final String network;
  final String mask;
  final String gateway;
  final String dns;

  const DhcpCisco({required this.network, required this.mask, required this.gateway, this.dns = ''});
}

class VlanCisco {
  final String id;
  final String nama;
  final String portAccess;
  final DhcpCisco? dhcp;

  const VlanCisco({required this.id, required this.nama, this.portAccess = '', this.dhcp});
}

class HasilCisco {
  final String sw;
  final String? router;

  const HasilCisco(this.sw, this.router);
}

final _polaPort = RegExp(
  r'^(fa|f|fastethernet|gi|g|gigabitethernet|e|eth|ethernet)\s*\d+(/\d+){1,2}(\s*-\s*\d+)?$',
  caseSensitive: false,
);

// Rapikan daftar port, contoh "Fa0/1-5 , fa0/10" -> "fa0/1-5, fa0/10".
String rapikanPort(String teks, String nama) {
  final daftar = teks.split(',').map((p) => p.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '')).where((p) => p.isNotEmpty).toList();
  // Port harus berbentuk fa0/1, g0/1, atau rentang fa0/1-5
  for (final p in daftar) {
    if (!_polaPort.hasMatch(p)) {
      throw GalatInput('Port "$p" di $nama tidak dikenali. Contoh yang benar: fa0/1-5 atau g0/1');
    }
  }
  return daftar.join(', ');
}

String _perintahInterface(String port) =>
    port.contains('-') || port.contains(',') ? 'interface range $port' : 'interface $port';

HasilCisco buatKonfigCisco({
  required List<VlanCisco> vlan,
  String portTrunk = '',
  String interfaceRouter = '',
}) {
  // Minimal satu VLAN
  if (vlan.isEmpty) throw const GalatInput('Tambahkan minimal satu VLAN dulu.');

  final sw = <String>['enable', 'conf t'];
  final akses = <String>[];
  final router = <String>[];
  final dipakai = <int>{};

  for (var i = 0; i < vlan.length; i++) {
    final v = vlan[i];
    final ke = 'VLAN baris ${i + 1}';

    // ID VLAN wajib angka 2–4094 dan tidak boleh kembar
    final id = bacaBulat(v.id, 'ID $ke');
    if (id < 2 || id > 4094) throw GalatInput('ID $ke harus 2–4094 (VLAN 1 sudah dipakai default).');
    if (!dipakai.add(id)) throw GalatInput('VLAN $id ditulis dua kali.');

    // Nama tidak boleh kosong, spasi diganti _ karena IOS menolak spasi
    final nama = v.nama.trim().replaceAll(RegExp(r'\s+'), '_');
    if (nama.isEmpty) throw GalatInput('Nama VLAN $id belum diisi.');
    if (nama.length > 32) throw GalatInput('Nama VLAN $id kepanjangan, maksimal 32 huruf.');

    sw.addAll(['vlan $id', ' name $nama', ' exit']);

    final port = rapikanPort(v.portAccess, 'VLAN $id');
    if (port.isNotEmpty) {
      akses.addAll([_perintahInterface(port), ' switchport mode access', ' switchport access vlan $id', ' exit']);
    }

    final d = v.dhcp;
    if (d != null) router.addAll(_dhcp(id, nama, d, interfaceRouter));
  }

  sw.addAll(akses);

  final trunk = rapikanPort(portTrunk, 'port trunk');
  if (trunk.isNotEmpty) {
    sw.addAll([_perintahInterface(trunk), ' switchport mode trunk', ' exit']);
  }
  sw.addAll(['end', 'write memory']);

  String? teksRouter;
  if (router.isNotEmpty) {
    final r = <String>['enable', 'conf t'];
    final ifr = interfaceRouter.trim().toLowerCase();
    if (ifr.isNotEmpty) r.addAll(['interface $ifr', ' no shutdown', ' exit']);
    teksRouter = [...r, ...router, 'end', 'write memory'].join('\n');
  }
  return HasilCisco(sw.join('\n'), teksRouter);
}

List<String> _dhcp(int id, String nama, DhcpCisco d, String interfaceRouter) {
  final hasil = <String>[];

  // Network, mask, gateway wajib valid dan satu jaringan
  final net = wajibIp(d.network, 'Network DHCP VLAN $id');
  final prefix = wajibPrefix(d.mask, 'Mask DHCP VLAN $id');
  if (prefix < 8 || prefix > 30) throw GalatInput('Mask DHCP VLAN $id kurang masuk akal, pakai /8 sampai /30.');
  if (network(net, prefix) != net) {
    throw GalatInput('Network DHCP VLAN $id harusnya ${keString(network(net, prefix))} (bukan ${keString(net)}).');
  }
  final gw = wajibIp(d.gateway, 'Gateway VLAN $id');
  if (!berisi(net, prefix, gw)) throw GalatInput('Gateway VLAN $id (${keString(gw)}) di luar jaringan ${keString(net)}/$prefix.');
  if (alamatKhusus(gw, prefix)) throw GalatInput('Gateway VLAN $id tidak boleh alamat network/broadcast.');

  // DNS boleh kosong, kalau diisi harus IP
  final dns = d.dns.trim().isEmpty ? null : wajibIp(d.dns, 'DNS VLAN $id');

  final mask = keString(maskDariPrefix(prefix));

  // Interface router opsional, kalau diisi bikin subinterface dot1Q
  final ifr = interfaceRouter.trim().toLowerCase();
  if (ifr.isNotEmpty) {
    if (!_polaPort.hasMatch(ifr) || ifr.contains('-')) {
      throw GalatInput('Interface router "$ifr" tidak dikenali. Contoh: g0/0');
    }
    hasil.addAll(['interface $ifr.$id', ' encapsulation dot1Q $id', ' ip address ${keString(gw)} $mask', ' exit']);
  }
  hasil.addAll([
    'ip dhcp excluded-address ${keString(gw)}',
    'ip dhcp pool $nama',
    ' network ${keString(net)} $mask',
    ' default-router ${keString(gw)}',
    if (dns != null) ' dns-server ${keString(dns)}',
    ' exit',
  ]);
  return hasil;
}
