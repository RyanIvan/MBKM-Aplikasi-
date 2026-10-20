class Kelas {
  final int id;
  final String nama;

  const Kelas({required this.id, required this.nama});

  factory Kelas.dariJson(Map<String, dynamic> j) => Kelas(id: j['id'] as int, nama: j['nama'] as String);

  Map<String, dynamic> keJson() => {'id': id, 'nama': nama};
}

/// Profil dari POST /token (bagian "pengguna") dan GET /saya.
class Pengguna {
  final int id;
  final String nama;
  final String email;
  final String peran; // siswa | guru | admin
  final String? nis;
  final Kelas? kelas;

  const Pengguna({required this.id, required this.nama, required this.email, required this.peran, this.nis, this.kelas});

  factory Pengguna.dariJson(Map<String, dynamic> j) => Pengguna(
        id: j['id'] as int,
        nama: j['nama'] as String,
        email: j['email'] as String,
        peran: j['peran'] as String,
        nis: j['nis'] as String?,
        kelas: j['kelas'] is Map ? Kelas.dariJson(Map<String, dynamic>.from(j['kelas'] as Map)) : null,
      );

  Map<String, dynamic> keJson() => {'id': id, 'nama': nama, 'email': email, 'peran': peran, 'nis': nis, 'kelas': kelas?.keJson()};

  String get inisial {
    final b = nama.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (b.isEmpty) return '?';
    return (b.length == 1 ? b[0][0] : b[0][0] + b[1][0]).toUpperCase();
  }
}
