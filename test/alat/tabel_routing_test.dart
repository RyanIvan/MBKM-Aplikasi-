import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mbkm/fitur/alat/galat_input.dart';
import 'package:mobile_mbkm/fitur/alat/tabel_routing/tabel_routing_logika.dart';

void main() {
  test('longest prefix match menang dari default route', () {
    final t = TabelRouting()..isiContoh();
    final h = t.cari('192.168.20.15');
    expect(h.terpilih!.teksDst, '192.168.20.0/24');
    expect(h.terpilih!.teksGateway, '10.30.30.2');
    expect(h.langkah.join('\n'), contains('/24'));
  });

  test('prefix seri dipilih distance terkecil', () {
    final t = TabelRouting()
      ..tambah('10.0.0.0/8', '1.1.1.2', '5')
      ..tambah('10.0.0.0/8', '1.1.1.3', '2');
    final h = t.cari('10.9.9.9');
    expect(h.terpilih!.teksGateway, '1.1.1.3');
    expect(h.langkah.join(), contains('distance terkecil'));
  });

  test('jatuh ke /16 atau default, dan tanpa rute paket dibuang', () {
    final t = TabelRouting()..isiContoh();
    expect(t.cari('192.168.5.1').terpilih!.teksDst, '192.168.0.0/16');
    expect(t.cari('8.8.8.8').terpilih!.teksDst, '0.0.0.0/0');
    final kosong = TabelRouting()..tambah('192.168.1.0/24', '10.0.0.1', '1');
    final h = kosong.cari('172.16.0.1');
    expect(h.terpilih, isNull);
    expect(h.langkah.last, contains('dibuang'));
  });

  test('input tidak valid', () {
    final t = TabelRouting();
    expect(() => t.tambah('192.168.1.5/24', '10.0.0.1', '1'), throwsA(isA<GalatInput>()));
    expect(() => t.tambah('192.168.1.0', '10.0.0.1', '1'), throwsA(isA<GalatInput>()));
    expect(() => t.tambah('192.168.1.0/24', 'router', '1'), throwsA(isA<GalatInput>()));
    expect(() => t.tambah('192.168.1.0/24', '10.0.0.1', '0'), throwsA(isA<GalatInput>()));
    expect(() => t.tambah('192.168.1.0/24', '10.0.0.1', 'satu'), throwsA(isA<GalatInput>()));
    t.tambah('192.168.1.0/24', '10.0.0.1', '1');
    expect(() => t.tambah('192.168.1.0/24', '10.0.0.1', '1'), throwsA(isA<GalatInput>()));
    expect(() => t.cari('999.1.1.1'), throwsA(isA<GalatInput>()));
  });
}
