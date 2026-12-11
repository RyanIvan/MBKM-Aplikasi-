# MIKRONET (Aplikasi Android)

Aplikasi pendamping platform belajar jaringan MIKRONET untuk siswa dan guru kelas XI TKJ SMKN 1 Sawit. Aplikasi ini memakai akun yang sama dengan web MIKRONET dan mengambil datanya lewat REST API `/api/v1`.

## Fitur

**Siswa**
- Masuk dengan akun web (token Bearer, sesi tersimpan di HP).
- Beranda 10 modul + progres belajar.
- Detail modul: baca PDF materi/bacaan, unduh untuk dibaca offline.
- Praktikum per langkah, kemajuan tersimpan ke server.
- Pengumpulan tugas: isi form, simpan draf, unggah foto dari kamera/galeri, kirim ke guru.
- Foto yang gagal terkirim karena sinyal masuk antrian dan dikirim ulang otomatis saat online.
- Ruang diskusi: buat topik, balas, ikuti topik.
- Notifikasi otomatis: balasan di topik yang dibuat/diikuti, modul baru terbit, LKPD dibuka guru, nilai keluar.

**Guru**
- Daftar kelas, rekap pengumpulan per modul, lihat foto kiriman siswa.
- Bank soal: tambah, ubah, hapus soal pretest/post-test.

**Bisa dipakai tanpa internet**
- Cheat-sheet perintah MikroTik/Cisco (cari, filter modul, salin, favorit).
- Panduan merakit antena wajan P2P.
- Alat TKJ: kalkulator subnet + 10 alat (satu per modul): konversi IP, VLAN Cisco, cek satu jaringan, titik fokus & sinyal, VLAN MikroTik, bandwidth, tabel routing, NAT MikroTik, VLSM, audit tabel IP.

## Struktur folder

```
lib/
  core/      api_client, sesi, konfig server, notif latar, rute, tema, widget umum
  data/      model JSON + db_lokal (SQLite: cache, antrian unggah, unduhan, favorit)
  screens/   login, dashboard (navigasi bawah), notifikasi, kalkulator subnet
  fitur/     satu folder per fitur (layar + layanan + logika)
assets/      logo, konten cheat-sheet & panduan antena
test/        unit test alat TKJ, cheat-sheet, db lokal, model, widget login
```

## Menjalankan

```
flutter pub get
flutter run
```

Server bawaan `https://mbkm-mikronet.id`. Untuk uji lokal, ketuk **Server** di halaman masuk lalu isi alamat laptop, misalnya `http://10.0.2.2:8091` dari emulator.

Pengujian:

```
flutter analyze
flutter test
```

## Paket utama

`http`, `shared_preferences`, `sqflite`, `path_provider`, `image_picker`, `pdfrx`, `workmanager`, `flutter_local_notifications`.

## Tim

Proyek MBKM Mikronet, Pendidikan Teknik Informatika dan Komputer, Universitas Sebelas Maret.
