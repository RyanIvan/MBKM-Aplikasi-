/// Validasi isian soal sebelum dikirim ke server.
/// Aturannya disamakan dengan web (Kuis::periksaSoal) supaya jarang kena 422.
class HasilPeriksa {
  final List<String> galat;
  final List<String> opsi; // opsi yang sudah dirapikan, siap dikirim

  const HasilPeriksa(this.galat, this.opsi);

  bool get valid => galat.isEmpty;
}

const hurufOpsi = ['A', 'B', 'C', 'D', 'E'];

String labelUntuk(String untuk) => switch (untuk) {
      'pre' => 'Pretest',
      'post' => 'Post-test',
      _ => 'Pre & post',
    };

HasilPeriksa periksaSoal({required String teks, required List<String> opsi, required int? kunci}) {
  final galat = <String>[];
  final t = teks.trim();
  final o = opsi.map((e) => e.trim()).toList();

  // pilihan kosong di akhir dibuang dulu, yang di tengah tetap dianggap salah
  while (o.isNotEmpty && o.last.isEmpty) {
    o.removeLast();
  }

  // cek panjang teks soal
  if (t.length < 5 || t.length > 1000) {
    galat.add('Teks soal harus 5 sampai 1000 karakter.');
  }

  // cek jumlah pilihan dan yang kosong di tengah
  if (o.length < 2) {
    galat.add('Isi minimal dua pilihan jawaban.');
  } else if (o.contains('')) {
    galat.add('Ada pilihan kosong di tengah. Isi atau hapus barisnya.');
  }
  if (o.length > 5) {
    galat.add('Maksimal lima pilihan (A sampai E).');
  }

  // cek pilihan kembar, huruf besar/kecil dianggap sama
  final kecil = o.where((e) => e.isNotEmpty).map((e) => e.toLowerCase()).toList();
  if (kecil.toSet().length != kecil.length) {
    galat.add('Ada dua pilihan yang sama.');
  }

  // cek kunci jawaban
  if (kunci == null || kunci < 0 || kunci >= o.length) {
    galat.add('Pilih jawaban yang benar.');
  }

  return HasilPeriksa(galat, o);
}
