import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mbkm/fitur/alat/galat_input.dart';
import 'package:mobile_mbkm/fitur/alat/nat_mikrotik/nat_mikrotik_logika.dart';

void main() {
  test('masquerade', () {
    expect(masquerade(' ether1 '), '/ip firewall nat add chain=srcnat out-interface=ether1 action=masquerade');
  });

  test('src-nat ke IP publik', () {
    expect(
      srcNat(srcAddress: '192.168.10.0/24', outInterface: 'ether1', ipPublik: '203.0.113.10'),
      '/ip firewall nat add chain=srcnat src-address=192.168.10.0/24 out-interface=ether1 action=src-nat to-addresses=203.0.113.10',
    );
  });

  test('port forwarding dst-nat', () {
    expect(
      dstNat(protokol: 'TCP', portPublik: '8080', ipLokal: '192.168.10.10', portLokal: '80', inInterface: 'ether1'),
      '/ip firewall nat add chain=dstnat in-interface=ether1 protocol=tcp dst-port=8080 action=dst-nat to-addresses=192.168.10.10 to-ports=80',
    );
    expect(
      dstNat(protokol: 'udp', portPublik: '1194', ipLokal: '10.0.0.5', portLokal: '1194', inInterface: 'ether1', ipPublik: '203.0.113.10'),
      contains('dst-address=203.0.113.10 protocol=udp dst-port=1194'),
    );
  });

  test('input tidak valid', () {
    expect(() => masquerade(''), throwsA(isA<GalatInput>()));
    expect(() => masquerade('ether 1'), throwsA(isA<GalatInput>()));
    expect(() => srcNat(srcAddress: '192.168.10.0/24', outInterface: 'ether1', ipPublik: '192.168.1.1'), throwsA(isA<GalatInput>()));
    expect(() => srcNat(srcAddress: '8.8.8.0/24', outInterface: 'ether1', ipPublik: '203.0.113.10'), throwsA(isA<GalatInput>()));
    expect(() => dstNat(protokol: 'tcp', portPublik: '0', ipLokal: '192.168.10.10', portLokal: '80', inInterface: 'ether1'), throwsA(isA<GalatInput>()));
    expect(() => dstNat(protokol: 'tcp', portPublik: '80', ipLokal: '192.168.10.10', portLokal: '70000', inInterface: 'ether1'), throwsA(isA<GalatInput>()));
    expect(() => dstNat(protokol: 'tcp', portPublik: '80', ipLokal: '8.8.8.8', portLokal: '80', inInterface: 'ether1'), throwsA(isA<GalatInput>()));
    expect(() => dstNat(protokol: 'icmp', portPublik: '80', ipLokal: '192.168.10.10', portLokal: '80', inInterface: 'ether1'), throwsA(isA<GalatInput>()));
  });
}
