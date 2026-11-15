import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mbkm/fitur/alat/audit_ip/audit_ip_logika.dart';
import 'package:mobile_mbkm/fitur/alat/galat_input.dart';

void main() {
  test('tabel bersih lulus audit', () {
    final h = auditIp('perangkat, interface, ip/prefix\n'
        'R1, ether1, 10.10.10.1/30\n'
        'R2, ether1, 10.10.10.2/30\n'
        '\n'
        'R1; ether2; 192.168.10.1/24\n'
        'PC1\teth0\t192.168.10.10/255.255.255.0');
    expect(h.lulus, isTrue);
    expect(h.entri.length, 4);
  });

  test('IP duplikat dan alamat network/broadcast', () {
    final h = auditIp('R1, ether2, 192.168.10.1/24\n'
        'PC1, eth0, 192.168.10.1/24\n'
        'PC2, eth0, 192.168.10.255/24\n'
        'PC3, eth0, 192.168.10.0/24');
    expect(h.lulus, isFalse);
    expect(h.jumlahGalat, 3);
    expect(h.temuan.any((t) => t.pesan.contains('dipakai dobel') && t.pesan.contains('baris 1') && t.pesan.contains('baris 2')), isTrue);
    expect(h.temuan.any((t) => t.pesan.contains('broadcast')), isTrue);
    expect(h.temuan.any((t) => t.pesan.contains('alamat network')), isTrue);
  });

  test('subnet tumpang tindih beda prefix jadi peringatan', () {
    final h = auditIp('R1, ether2, 192.168.10.1/24\nR2, ether2, 192.168.10.129/25');
    expect(h.jumlahGalat, 0);
    expect(h.jumlahPeringatan, 1);
    expect(h.temuan.single.tingkat, Tingkat.peringatan);
    // contoh bawaan punya semua jenis temuan
    final c = auditIp(contohAudit);
    expect(c.jumlahGalat, greaterThanOrEqualTo(2));
    expect(c.jumlahPeringatan, greaterThanOrEqualTo(1));
  });

  test('format salah dan input kosong', () {
    final h = auditIp('R1, ether1\nR2, ether1, 10.0.0.300/24\nR3, , 10.0.0.1/24\nR4, ether1, 10.0.0.2/24');
    expect(h.jumlahGalat, 3);
    expect(h.entri.length, 1);
    expect(h.temuan.first.tingkat, Tingkat.galat);
    expect(() => auditIp('   '), throwsA(isA<GalatInput>()));
    expect(() => auditIp('perangkat, interface, ip/prefix'), throwsA(isA<GalatInput>()));
  });
}
