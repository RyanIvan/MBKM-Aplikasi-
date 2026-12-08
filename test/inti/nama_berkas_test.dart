import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_mbkm/core/api_client.dart';

void main() {
  const jpeg = [0xFF, 0xD8, 0xFF, 0xE0, 0, 0, 0, 0, 0, 0, 0, 0];
  const png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0];
  final webp = 'RIFF____WEBP'.codeUnits;

  test('PNG yang dikecilkan jadi JPEG diberi ekstensi .jpg', () {
    expect(Api.namaSesuaiIsi('scaled_tabel-routing.png', jpeg), 'tabel-routing.jpg');
  });

  test('nama yang sudah cocok tidak diubah', () {
    expect(Api.namaSesuaiIsi('bukti.png', png), 'bukti.png');
    expect(Api.namaSesuaiIsi('foto.jpeg', jpeg), 'foto.jpeg');
    expect(Api.namaSesuaiIsi('layar.webp', webp), 'layar.webp');
  });

  test('berkas bukan gambar (rsc, pdf) dibiarkan', () {
    expect(Api.namaSesuaiIsi('konfig.rsc', '/ip address'.codeUnits), 'konfig.rsc');
  });

  test('nama tanpa ekstensi diberi ekstensi sesuai isi', () {
    expect(Api.namaSesuaiIsi('IMG_20261211', png), 'IMG_20261211.png');
  });
}
