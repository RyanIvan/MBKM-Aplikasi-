import '../galat_input.dart';
import '../ipv4.dart';

final _polaInterface = RegExp(r'^[A-Za-z][\w\-.]*$');

// nama interface kayak ether1, wlan1, pppoe-out1
String _cekInterface(String teks, String nama) {
  final t = teks.trim();
  if (t.isEmpty) throw GalatInput('$nama belum diisi, contoh ether1.');
  if (!_polaInterface.hasMatch(t)) throw GalatInput('$nama "$t" tidak valid, contoh ether1.');
  return t;
}

// port harus 1-65535
int cekPort(String teks, String nama) {
  final p = bacaBulat(teks, nama);
  if (p < 1 || p > 65535) throw GalatInput('$nama harus 1–65535.');
  return p;
}

// masquerade: semua lan keluar pakai ip wan
String masquerade(String outInterface) {
  final out = _cekInterface(outInterface, 'Interface WAN');
  return '/ip firewall nat add chain=srcnat out-interface=$out action=masquerade';
}

// src-nat ke ip publik statis
String srcNat({required String srcAddress, required String outInterface, required String ipPublik}) {
  final lan = wajibCidr(srcAddress, 'Jaringan lokal');
  if (!lan.alamatNetwork) throw GalatInput('Jaringan lokal harus alamat network, maksudnya ${lan.teksNetwork}?');
  if (!ipPrivat(lan.net)) throw const GalatInput('Jaringan lokal harus IP privat (10.x, 172.16–31.x, atau 192.168.x).');
  final out = _cekInterface(outInterface, 'Interface WAN');
  final publik = wajibIp(ipPublik, 'IP publik');
  if (ipPrivat(publik)) throw const GalatInput('IP publik kok IP privat? Isi IP publik dari ISP.');
  return '/ip firewall nat add chain=srcnat src-address=${lan.teksNetwork} out-interface=$out '
      'action=src-nat to-addresses=${keString(publik)}';
}

// port forwarding dari luar ke server lokal
String dstNat({
  required String protokol,
  required String portPublik,
  required String ipLokal,
  required String portLokal,
  required String inInterface,
  String ipPublik = '',
}) {
  final proto = protokol.trim().toLowerCase();
  if (proto != 'tcp' && proto != 'udp') throw const GalatInput('Protokol cuma bisa tcp atau udp.');
  final masuk = _cekInterface(inInterface, 'Interface WAN');
  final pPublik = cekPort(portPublik, 'Port publik');
  final lokal = wajibIp(ipLokal, 'IP server lokal');
  if (!ipPrivat(lokal)) throw const GalatInput('IP server lokal harus IP privat, contoh 192.168.10.10.');
  final pLokal = cekPort(portLokal, 'Port lokal');
  final tujuan = ipPublik.trim().isEmpty ? '' : ' dst-address=${keString(wajibIp(ipPublik, 'IP publik'))}';
  return '/ip firewall nat add chain=dstnat in-interface=$masuk$tujuan protocol=$proto dst-port=$pPublik '
      'action=dst-nat to-addresses=${keString(lokal)} to-ports=$pLokal';
}
