// Galat input dari siswa. Pesannya langsung ditampilkan di layar, jadi tulis yang ramah.
class GalatInput implements Exception {
  final String pesan;

  const GalatInput(this.pesan);

  @override
  String toString() => pesan;
}

// Baca angka desimal, koma dianggap titik (1,5 = 1.5).
double bacaAngka(String teks, String nama) {
  final t = teks.trim().replaceAll(',', '.');
  if (t.isEmpty) throw GalatInput('$nama belum diisi.');
  final n = double.tryParse(t);
  if (n == null || !n.isFinite) throw GalatInput('$nama harus berupa angka, contoh 12.5');
  return n;
}

// Baca bilangan bulat.
int bacaBulat(String teks, String nama) {
  final t = teks.trim();
  if (t.isEmpty) throw GalatInput('$nama belum diisi.');
  final n = RegExp(r'^-?\d{1,12}$').hasMatch(t) ? int.tryParse(t) : null;
  if (n == null) throw GalatInput('$nama harus bilangan bulat, contoh 10');
  return n;
}
