import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mbkm/fitur/alat/galat_input.dart';
import 'package:mobile_mbkm/fitur/alat/ipv4.dart';
import 'package:mobile_mbkm/fitur/alat/vlan_mikrotik/vlan_mikrotik_logika.dart';

void main() {
  test('skrip lengkap dengan urutan benar', () {
    final s = buatSkripVlan(
      bridge: 'br1',
      portTrunk: 'ether1',
      vlan: const [VlanMikrotik(id: '10', nama: 'Ruang Guru', gateway: '192.168.10.1/24', portAccess: 'ether2')],
      dhcp: true,
    );
    final b = s.split('\n');
    expect(b.first, '/interface bridge add name=br1 vlan-filtering=no');
    expect(b, containsAllInOrder([
      '/interface bridge port add bridge=br1 interface=ether1',
      '/interface bridge port add bridge=br1 interface=ether2 pvid=10',
      '/interface bridge vlan add bridge=br1 tagged=br1,ether1 untagged=ether2 vlan-ids=10',
      '/interface vlan add interface=br1 name=vlan10 vlan-id=10 comment="Ruang Guru"',
      '/ip address add address=192.168.10.1/24 interface=vlan10',
      '/ip pool add name=pool-vlan10 ranges=192.168.10.2-192.168.10.254',
      '/ip dhcp-server add name=dhcp-vlan10 interface=vlan10 address-pool=pool-vlan10 disabled=no',
      '/ip dhcp-server network add address=192.168.10.0/24 gateway=192.168.10.1 dns-server=8.8.8.8',
    ]));
    expect(b.last, '/interface bridge set br1 vlan-filtering=yes');
  });

  test('tanpa dhcp dan tanpa port access', () {
    final s = buatSkripVlan(bridge: 'br1', portTrunk: 'ether1 ether5', vlan: const [VlanMikrotik(id: '99', nama: '', gateway: '10.99.0.1/24')]);
    expect(s, isNot(contains('/ip pool')));
    expect(s, contains('tagged=br1,ether1,ether5 vlan-ids=99'));
    expect(s, isNot(contains('untagged')));
  });

  test('rentang pool melewati gateway di tengah', () {
    expect(rentangPool(parseIp('10.0.0.5')!, 29), '10.0.0.1-10.0.0.4,10.0.0.6');
    expect(rentangPool(parseIp('10.0.0.6')!, 29), '10.0.0.1-10.0.0.5');
  });

  test('input tidak valid', () {
    const ok = VlanMikrotik(id: '10', nama: 'A', gateway: '192.168.10.1/24', portAccess: 'ether2');
    expect(() => buatSkripVlan(bridge: '', portTrunk: 'ether1', vlan: const [ok]), throwsA(isA<GalatInput>()));
    expect(() => buatSkripVlan(bridge: 'br1', portTrunk: '', vlan: const [ok]), throwsA(isA<GalatInput>()));
    expect(() => buatSkripVlan(bridge: 'br1', portTrunk: 'ether2', vlan: const [ok]), throwsA(isA<GalatInput>()));
    expect(
      () => buatSkripVlan(bridge: 'br1', portTrunk: 'ether1', vlan: const [VlanMikrotik(id: '10', nama: 'A', gateway: '192.168.10.0/24')]),
      throwsA(isA<GalatInput>()),
    );
    expect(
      () => buatSkripVlan(bridge: 'br1', portTrunk: 'ether1', vlan: const [
        ok,
        VlanMikrotik(id: '20', nama: 'B', gateway: '192.168.10.129/25'),
      ]),
      throwsA(isA<GalatInput>()),
    );
    expect(
      () => buatSkripVlan(bridge: 'br1', portTrunk: 'ether1', vlan: const [VlanMikrotik(id: '0', nama: 'A', gateway: '10.0.0.1/24')]),
      throwsA(isA<GalatInput>()),
    );
  });
}
