import 'package:flutter/material.dart';

import '../core/sesi.dart';
import '../core/tema.dart';
import '../fitur/alat/alat_screen.dart';
import '../fitur/bank_soal/bank_soal_screen.dart';
import '../fitur/beranda/beranda_screen.dart';
import '../fitur/diskusi/diskusi_screen.dart';
import '../fitur/guru_kelas/kelas_screen.dart';
import '../fitur/modul/unduhan_screen.dart';
import '../fitur/profil/profil_screen.dart';

/// Kerangka utama setelah login: navigasi bawah, isinya beda untuk siswa dan guru.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _Tab {
  final String label;
  final IconData ikon;
  final IconData ikonAktif;
  final Widget halaman;

  const _Tab(this.label, this.ikon, this.ikonAktif, this.halaman);
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

  List<_Tab> get _tabs => Sesi.i.guru
      ? const [
          _Tab('Kelas', Icons.groups_outlined, Icons.groups_rounded, KelasScreen()),
          _Tab('Bank Soal', Icons.quiz_outlined, Icons.quiz_rounded, BankSoalScreen()),
          _Tab('Diskusi', Icons.forum_outlined, Icons.forum_rounded, DiskusiScreen()),
          _Tab('Alat TKJ', Icons.handyman_outlined, Icons.handyman_rounded, AlatScreen()),
          _Tab('Profil', Icons.person_outline_rounded, Icons.person_rounded, ProfilScreen()),
        ]
      : const [
          _Tab('Beranda', Icons.home_outlined, Icons.home_rounded, BerandaScreen()),
          _Tab('Diskusi', Icons.forum_outlined, Icons.forum_rounded, DiskusiScreen()),
          _Tab('Alat TKJ', Icons.handyman_outlined, Icons.handyman_rounded, AlatScreen()),
          _Tab('Unduhan', Icons.download_for_offline_outlined, Icons.download_for_offline_rounded, UnduhanScreen()),
          _Tab('Profil', Icons.person_outline_rounded, Icons.person_rounded, ProfilScreen()),
        ];

  @override
  Widget build(BuildContext context) {
    final tabs = _tabs;
    return Scaffold(
      // IndexedStack biar posisi gulir tiap tab tidak hilang waktu pindah tab
      body: IndexedStack(index: _currentIndex, children: [for (final t in tabs) t.halaman]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: [
          for (final t in tabs)
            NavigationDestination(icon: Icon(t.ikon), selectedIcon: Icon(t.ikonAktif, color: Warna.primer), label: t.label),
        ],
      ),
    );
  }
}
