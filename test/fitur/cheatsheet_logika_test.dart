import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mbkm/fitur/cheatsheet/cheatsheet_logika.dart';

void main() {
  const kartu = [
    KartuCheat(kunci: 'p3-1', modul: 3, topik: 'MikroTik & Winbox', judul: 'Atur IP address', kode: '/ip address add address=192.168.1.1/24 interface=ether2', ket: 'Pasang IP di ether2.'),
    KartuCheat(kunci: 'p5-1', modul: 5, topik: 'VLAN', judul: 'Buat VLAN 10', kode: '/interface vlan add name=vlan10 vlan-id=10 interface=ether2', ket: 'VLAN untuk lab.'),
    KartuCheat(kunci: 'p8-1', modul: 8, topik: 'NAT & gateway', judul: 'Masquerade', kode: '/ip firewall nat add chain=srcnat action=masquerade out-interface=ether1', ket: 'Bagi internet ke LAN.'),
    KartuCheat(kunci: 'p8-2', modul: 8, topik: 'NAT & gateway', judul: 'Port forwarding', kode: '/ip firewall nat add chain=dstnat dst-port=80 protocol=tcp action=dst-nat', ket: 'Buka akses WEB server dari luar.'),
  ];

  group('saring', () {
    test('tanpa filter mengembalikan semua', () {
      expect(saring(kartu).length, 4);
    });

    test('cari tidak peka huruf besar di judul, kode, dan ket', () {
      expect(saring(kartu, q: 'MASQUERADE').map((k) => k.kunci), ['p8-1']);
      expect(saring(kartu, q: 'Vlan-ID').map((k) => k.kunci), ['p5-1']);
      expect(saring(kartu, q: 'web server').map((k) => k.kunci), ['p8-2']);
      expect(saring(kartu, q: '  ether2 ').length, 2);
      expect(saring(kartu, q: 'tidak ada'), isEmpty);
    });

    test('filter modul', () {
      expect(saring(kartu, modul: 8).map((k) => k.kunci), ['p8-1', 'p8-2']);
      expect(saring(kartu, modul: 6), isEmpty);
      expect(saring(kartu, modul: 8, q: 'port').map((k) => k.kunci), ['p8-2']);
    });

    test('filter favorit', () {
      expect(saring(kartu, favorit: {'p3-1', 'p8-2'}).map((k) => k.kunci), ['p3-1', 'p8-2']);
      expect(saring(kartu, favorit: {}), isEmpty);
      expect(saring(kartu, favorit: {'p3-1', 'p8-2'}, modul: 8).map((k) => k.kunci), ['p8-2']);
    });
  });

  test('kelompokkan per modul dan topik, urut modul', () {
    final g = kelompokkan([kartu[2], kartu[0], kartu[3], kartu[1]]);
    expect(g.map((x) => x.modul), [3, 5, 8]);
    expect(g.last.kartu.map((k) => k.kunci), ['p8-1', 'p8-2']);
    expect(daftarModul(kartu), [3, 5, 8]);
  });

  test('aset cheatsheet.json terbaca utuh', () {
    final j = jsonDecode(File('assets/konten/cheatsheet.json').readAsStringSync()) as Map<String, dynamic>;
    final semua = bacaKartu(j);
    expect(semua.length, 76);
    expect(daftarModul(semua), [3, 5, 6, 7, 8]);
    expect(semua.map((k) => k.kunci).toSet().length, semua.length);
  });
}
