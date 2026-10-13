import 'package:flutter/material.dart';

class MateriScreen extends StatefulWidget {
  const MateriScreen({super.key});

  @override
  State<MateriScreen> createState() => _MateriScreenState();
}

class _MateriScreenState extends State<MateriScreen> {
  // Model Data Dummy Materi
  final List<Map<String, dynamic>> _materiList = [
    {
      'pertemuan': 'Pertemuan 1',
      'title': 'IP Address dan Cisco Dasar',
      'description': 'Pengenalan IP v4, Subnetting, dan Perintah Dasar Cisco IOS',
      'size': '2.4 MB',
      'status': 'Tersimpan', // Tersimpan, Mengunduh, Belum, Gagal
      'progress': 100,
    },
    {
      'pertemuan': 'Pertemuan 2',
      'title': 'Merancang Topologi Jaringan',
      'description': 'Studi Kasus Desain Jaringan LAN dan VLAN pada Packet Tracer',
      'size': '3.1 MB',
      'status': 'Mengunduh',
      'progress': 64,
    },
    {
      'pertemuan': 'Pertemuan 3',
      'title': 'Winbox dan MikroTik',
      'description': 'Login Winbox dan konfigurasi IP router MikroTik',
      'size': '2.8 MB',
      'status': 'Belum',
      'progress': 0,
    },
    {
      'pertemuan': 'Pertemuan 4',
      'title': 'Wajanbolic dan Wireless P2P',
      'description': 'Konfigurasi Wireless Access Point dan Antena P2P',
      'size': '3.4 MB',
      'status': 'Belum',
      'progress': 0,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Judul & Subjudul
              const Text(
                'Materi',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Baca di website atau unduh untuk belajar offline',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 16),

              // Banner Informasi Tersimpan & Tombol Unduh Semua
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBF0),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFFECC8)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.folder_zip_rounded, size: 18, color: Colors.amber),
                        SizedBox(width: 8),
                        Text(
                          '1 dari 4 tersimpan 2.4 MB',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    GestureDetector(
                      onTap: () {
                        // Logika unduh semua materi
                      },
                      child: const Text(
                        'Unduh semua',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0D67C6),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Daftar Kartu Materi
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _materiList.length,
                itemBuilder: (context, index) {
                  final item = _materiList[index];
                  return _buildMateriCard(item);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Widget Kartu Materi
  Widget _buildMateriCard(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner Biru Judul Pertemuan
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF0D67C6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['pertemuan'],
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item['title'],
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PDF  ${item['size']}',
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              _buildChipStatus(item['status'], item['progress']),
            ],
          ),

          const SizedBox(height: 12),

          // Action Buttons: Website & Action (Unduh/Buka Offline)
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    // Aksi buka link website
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 14, color: Color(0xFF0D67C6)),
                  label: const Text(
                    'Website',
                    style: TextStyle(fontSize: 12, color: Color(0xFF0D67C6), fontWeight: FontWeight.bold),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildActionButton(item),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Widget Chip Status (Tersimpan, Mengunduh %, Belum diunduh, Gagal)
  Widget _buildChipStatus(String status, int progress) {
    if (status == 'Tersimpan') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFDCFCE7),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          'Tersimpan',
          style: TextStyle(fontSize: 11, color: Color(0xFF16A34A), fontWeight: FontWeight.bold),
        ),
      );
    } else if (status == 'Mengunduh') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          '$progress%',
          style: const TextStyle(fontSize: 11, color: Color(0xFFD97706), fontWeight: FontWeight.bold),
        ),
      );
    } else if (status == 'Gagal') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          'Gagal',
          style: TextStyle(fontSize: 11, color: Color(0xFFDC2626), fontWeight: FontWeight.bold),
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          'Belum diunduh',
          style: TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500),
        ),
      );
    }
  }

  // Widget Tombol Aksi Kanan
  Widget _buildActionButton(Map<String, dynamic> item) {
    String status = item['status'];

    if (status == 'Tersimpan') {
      return ElevatedButton.icon(
        onPressed: () {
          _showDetailBottomSheet(item);
        },
        icon: const Icon(Icons.check_circle_outline_rounded, size: 14, color: Color(0xFF16A34A)),
        label: const Text('Buka Offline', style: TextStyle(fontSize: 12, color: Color(0xFF16A34A), fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: const Color(0xFFDCFCE7),
          padding: const EdgeInsets.symmetric(vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    } else if (status == 'Mengunduh') {
      return ElevatedButton(
        onPressed: () {},
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: const Color(0xFFE8F2FC),
          padding: const EdgeInsets.symmetric(vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Text(
          'Mengunduh... ${item['progress']}%',
          style: const TextStyle(fontSize: 11, color: Color(0xFF0D67C6), fontWeight: FontWeight.bold),
        ),
      );
    } else {
      return ElevatedButton.icon(
        onPressed: () {
          _showDetailBottomSheet(item);
        },
        icon: const Icon(Icons.download_rounded, size: 14, color: Colors.white),
        label: const Text('Unduh', style: TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: const Color(0xFF0D67C6),
          padding: const EdgeInsets.symmetric(vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  // Modal Bottom Sheet Detail Materi Sesuai Gambar Figma
  void _showDetailBottomSheet(Map<String, dynamic> item) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item['pertemuan'],
                style: const TextStyle(fontSize: 12, color: Color(0xFF0D67C6), fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                item['title'],
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 4),
              Text(
                item['description'],
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 16),

              // Info Boxes (Format, Ukuran, Status)
              Row(
                children: [
                  _buildDetailInfoBox('Format', 'PDF'),
                  const SizedBox(width: 8),
                  _buildDetailInfoBox('Ukuran', item['size']),
                  const SizedBox(width: 8),
                  _buildDetailInfoBox('Status', item['status'] == 'Tersimpan' ? 'Tersimpan' : 'Belum diunduh'),
                ],
              ),

              const SizedBox(height: 16),

              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBF0),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  '• Materi offline bisa dibuka tanpa internet.',
                  style: TextStyle(fontSize: 11, color: Color(0xFF1E293B)),
                ),
              ),

              const SizedBox(height: 20),

              // Tombol Unduh Utama
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.download_rounded, color: Colors.white, size: 18),
                  label: Text(
                    'Unduh Materi (${item['size']})',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D67C6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // Tombol Buka Website
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.open_in_new_rounded, color: Color(0xFF0D67C6), size: 16),
                  label: const Text(
                    'Buka Website',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0D67C6)),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailInfoBox(String label, String val) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
            const SizedBox(height: 2),
            Text(
              val,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}