import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mbkm/fitur/alat/galat_input.dart';
import 'package:mobile_mbkm/fitur/alat/ipv4.dart';

void main() {
  test('parse dan keString bolak-balik', () {
    final ip = parseIp('192.168.1.10')!;
    expect(ip, 0xC0A8010A);
    expect(keString(ip), '192.168.1.10');
    expect(keBiner(ip), '11000000.10101000.00000001.00001010');
  });

  test('IP tidak valid ditolak', () {
    for (final s in ['', '1.2.3', '1.2.3.4.5', '256.1.1.1', '1.2.3.a', '1..2.3', ' -1.2.3.4', '1.2.3.1000']) {
      expect(parseIp(s), isNull, reason: s);
    }
    expect(() => wajibIp('300.1.1.1', 'IP'), throwsA(isA<GalatInput>()));
    expect(() => wajibIp('  ', 'IP'), throwsA(isA<GalatInput>()));
  });

  test('prefix <-> mask', () {
    expect(keString(maskDariPrefix(24)), '255.255.255.0');
    expect(keString(maskDariPrefix(0)), '0.0.0.0');
    expect(keString(maskDariPrefix(32)), '255.255.255.255');
    expect(keString(maskDariPrefix(20)), '255.255.240.0');
    expect(prefixDariMask(parseIp('255.255.255.192')!), 26);
    expect(prefixDariMask(parseIp('255.0.255.0')!), isNull);
    expect(parsePrefix('/27'), 27);
    expect(parsePrefix('255.255.0.0'), 16);
    expect(parsePrefix('33'), isNull);
    expect(parsePrefix('abc'), isNull);
  });

  test('network, broadcast, berisi', () {
    final ip = parseIp('192.168.10.77')!;
    expect(keString(network(ip, 26)), '192.168.10.64');
    expect(keString(broadcast(ip, 26)), '192.168.10.127');
    expect(berisi(parseIp('192.168.10.0')!, 24, ip), isTrue);
    expect(berisi(parseIp('192.168.11.0')!, 24, ip), isFalse);
    expect(berisi(0, 0, ip), isTrue);
    expect(jumlahHost(26), 62);
    expect(alamatKhusus(parseIp('192.168.10.64')!, 26), isTrue);
    expect(alamatKhusus(parseIp('192.168.10.65')!, 26), isFalse);
  });

  test('Cidr parse, tumpang, privat', () {
    final a = Cidr.parse('10.0.0.5/255.255.255.0')!;
    expect(a.prefix, 24);
    expect(a.teksNetwork, '10.0.0.0/24');
    expect(a.alamatNetwork, isFalse);
    final b = Cidr.parse('10.0.0.0/16')!;
    expect(a.tumpang(b), isTrue);
    expect(Cidr.parse('10.1.0.0/24')!.tumpang(a), isFalse);
    expect(Cidr.parse('10.0.0.1'), isNull);
    expect(Cidr.parse('10.0.0.1/'), isNull);
    expect(() => wajibCidr('10.0.0.1/40', 'Network'), throwsA(isA<GalatInput>()));
    expect(ipPrivat(parseIp('172.20.1.1')!), isTrue);
    expect(ipPrivat(parseIp('172.32.1.1')!), isFalse);
    expect(ipPrivat(parseIp('8.8.8.8')!), isFalse);
  });
}
