import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mbkm/fitur/alat/cisco_vlan/cisco_vlan_logika.dart';
import 'package:mobile_mbkm/fitur/alat/galat_input.dart';

void main() {
  test('switch: vlan, access, trunk', () {
    final h = buatKonfigCisco(
      vlan: const [VlanCisco(id: '10', nama: 'Guru TU', portAccess: 'Fa0/1 - 5')],
      portTrunk: 'g0/1',
    );
    final b = h.sw.split('\n');
    expect(b.first, 'enable');
    expect(b, containsAllInOrder(['conf t', 'vlan 10', ' name Guru_TU', 'interface range fa0/1-5', ' switchport mode access', ' switchport access vlan 10', 'interface g0/1', ' switchport mode trunk', 'end', 'write memory']));
    expect(h.router, isNull);
  });

  test('router: dhcp pool + subinterface', () {
    final h = buatKonfigCisco(
      vlan: const [
        VlanCisco(id: '20', nama: 'SISWA', dhcp: DhcpCisco(network: '192.168.20.0', mask: '/24', gateway: '192.168.20.1', dns: '8.8.8.8')),
      ],
      interfaceRouter: 'g0/0',
    );
    final r = h.router!;
    expect(r, contains('interface g0/0.20\n encapsulation dot1Q 20\n ip address 192.168.20.1 255.255.255.0'));
    expect(r, contains('ip dhcp excluded-address 192.168.20.1'));
    expect(r, contains('ip dhcp pool SISWA\n network 192.168.20.0 255.255.255.0\n default-router 192.168.20.1\n dns-server 8.8.8.8'));
    expect(r.trim().endsWith('write memory'), isTrue);
  });

  test('id VLAN tidak valid atau kembar', () {
    expect(() => buatKonfigCisco(vlan: const [VlanCisco(id: '1', nama: 'A')]), throwsA(isA<GalatInput>()));
    expect(() => buatKonfigCisco(vlan: const [VlanCisco(id: '5000', nama: 'A')]), throwsA(isA<GalatInput>()));
    expect(() => buatKonfigCisco(vlan: const [VlanCisco(id: 'x', nama: 'A')]), throwsA(isA<GalatInput>()));
    expect(
      () => buatKonfigCisco(vlan: const [VlanCisco(id: '10', nama: 'A'), VlanCisco(id: '10', nama: 'B')]),
      throwsA(isA<GalatInput>()),
    );
    expect(() => buatKonfigCisco(vlan: const []), throwsA(isA<GalatInput>()));
  });

  test('port dan dhcp salah', () {
    expect(() => buatKonfigCisco(vlan: const [VlanCisco(id: '10', nama: 'A', portAccess: 'ether1')]), throwsA(isA<GalatInput>()));
    expect(() => buatKonfigCisco(vlan: const [VlanCisco(id: '10', nama: '')]), throwsA(isA<GalatInput>()));
    expect(
      () => buatKonfigCisco(vlan: const [
        VlanCisco(id: '10', nama: 'A', dhcp: DhcpCisco(network: '192.168.10.0', mask: '255.255.255.0', gateway: '192.168.11.1')),
      ]),
      throwsA(isA<GalatInput>()),
    );
    expect(
      () => buatKonfigCisco(vlan: const [
        VlanCisco(id: '10', nama: 'A', dhcp: DhcpCisco(network: '192.168.10.5', mask: '24', gateway: '192.168.10.1')),
      ]),
      throwsA(isA<GalatInput>()),
    );
  });
}
