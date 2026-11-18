import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mbkm/data/db_lokal.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    await DbLokal.i.tutup();
    DbLokal.i.jalurUji = inMemoryDatabasePath;
  });

  test('cache json disimpan dan ditimpa', () async {
    await DbLokal.i.simpanCache('modul_daftar', {'data': [1, 2]});
    await DbLokal.i.simpanCache('modul_daftar', {'data': [3]});
    final c = await DbLokal.i.ambilCache('modul_daftar');
    expect(c!.isi, {'data': [3]});
    expect(await DbLokal.i.ambilCache('tidak_ada'), isNull);
    await DbLokal.i.bersihkanCache();
    expect(await DbLokal.i.ambilCache('modul_daftar'), isNull);
  });

  test('antrian unggah: tambah, saring per modul, gagal, hapus', () async {
    final a = await DbLokal.i.tambahAntrian(modulId: 3, butir: 'foto_topologi', jalur: '/x/a.jpg', nama: 'a.jpg');
    await DbLokal.i.tambahAntrian(modulId: 5, butir: 'foto_winbox', jalur: '/x/b.jpg', nama: 'b.jpg');
    expect(await DbLokal.i.jumlahAntrian(), 2);
    expect((await DbLokal.i.daftarAntrian(modulId: 3)).single['nama'], 'a.jpg');
    await DbLokal.i.catatGagal(a, 'timeout');
    final r = (await DbLokal.i.daftarAntrian(modulId: 3)).single;
    expect(r['percobaan'], 1);
    expect(r['galat'], 'timeout');
    await DbLokal.i.hapusAntrian(a);
    expect(await DbLokal.i.jumlahAntrian(), 1);
  });

  test('unduhan unik per modul dan jenis', () async {
    await DbLokal.i.simpanUnduhan(modulId: 1, modulNomor: 1, jenis: 'materi', judul: 'M1', jalur: '/p/1.pdf', ukuran: 100);
    await DbLokal.i.simpanUnduhan(modulId: 1, modulNomor: 1, jenis: 'materi', judul: 'M1', jalur: '/p/1b.pdf', ukuran: 200);
    await DbLokal.i.simpanUnduhan(modulId: 1, modulNomor: 1, jenis: 'bacaan', judul: 'M1', jalur: '/p/1c.pdf', ukuran: 50);
    expect((await DbLokal.i.daftarUnduhan()).length, 2);
    expect((await DbLokal.i.cariUnduhan(1, 'materi'))!['ukuran'], 200);
  });

  test('favorit cheat-sheet bolak-balik', () async {
    expect(await DbLokal.i.ubahFavorit('p5-vlan'), isTrue);
    expect(await DbLokal.i.favorit(), {'p5-vlan'});
    expect(await DbLokal.i.ubahFavorit('p5-vlan'), isFalse);
    expect(await DbLokal.i.favorit(), isEmpty);
  });
}
