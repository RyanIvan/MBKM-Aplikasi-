import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mbkm/data/model/diskusi.dart';
import 'package:mobile_mbkm/data/model/modul.dart';
import 'package:mobile_mbkm/data/model/pengguna.dart';

void main() {
  test('Pengguna dari JSON /saya + inisial', () {
    final p = Pengguna.dariJson({
      'id': 3, 'nama': 'Siti Aminah', 'email': 's@x.id', 'peran': 'siswa', 'nis': '2201',
      'kelas': {'id': 1, 'nama': 'XI TKJ 1'},
    });
    expect(p.inisial, 'SA');
    expect(p.kelas!.nama, 'XI TKJ 1');
    expect(Pengguna.dariJson(p.keJson()).nis, '2201');
  });

  test('Modul: langkah yang bisa dibuka di aplikasi', () {
    final m = Modul.dariJson({
      'id': 4, 'nomor': 4, 'judul': 'Antena', 'status': 'terbit', 'persen': 50,
      'langkah': [
        {'kunci': 'materi', 'judul': 'Materi', 'status': 'selesai'},
        {'kunci': 'simulasi', 'judul': 'Simulasi', 'status': 'belum'},
      ],
    });
    expect(m.terbit, isTrue);
    expect(m.langkah.map((l) => l.adaDiAplikasi), [true, false]);
  });

  test('Topik dan notifikasi dari JSON API diskusi', () {
    final t = Topik.dariJson({
      'id': 9, 'judul': 'IP tidak dapat', 'isi': 'DHCP gagal',
      'penulis': {'id': 3, 'nama': 'Siti', 'peran': 'siswa'},
      'ruang': {'id': 0, 'nama': 'Umum'}, 'modul': {'id': 5, 'nomor': 5, 'judul': 'VLAN'},
      'jumlah_balasan': 2, 'dibuat_pada': '2026-12-10 10:00:00', 'aktivitas_pada': '2026-12-10 11:00:00',
    });
    expect(t.modulNomor, 5);
    expect(t.balasan, isEmpty);
    final n = Notifikasi.dariJson({
      'id': 12, 'jenis': 'balasan', 'judul': 'Balasan baru', 'isi': 'Coba cek pool',
      'tautan': {'jenis': 'diskusi', 'id': 9}, 'dibaca': false, 'dibuat_pada': '2026-12-10 11:00:00',
    });
    expect((n.tautanJenis, n.tautanId), ('diskusi', 9));
  });
}
