import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SubnetCalculatorScreen extends StatefulWidget {
  const SubnetCalculatorScreen({super.key});

  @override
  State<SubnetCalculatorScreen> createState() => _SubnetCalculatorScreenState();
}

class _SubnetCalculatorScreenState extends State<SubnetCalculatorScreen> {
  int _selectedTab = 0; // 0 = Hitung IP, 1 = Bagi Subnet

  final TextEditingController _ipController = TextEditingController(text: "192.168.11.0");
  int _prefix = 24;
  int _subnetDivideCount = 4; // Default pembagian subnet (2, 4, 8, 16)

  // List Prefix cepat
  final List<int> _quickPrefixes = [24, 25, 26, 27, 28, 29, 30];

  @override
  void dispose() {
    _ipController.dispose();
    super.dispose();
  }

  // Helper untuk salin teks
  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label berhasil disalin!'),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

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
              // Judul & Subjudul Header
              const Text(
                'Kalkulator Subnet',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Alat bantu hitung IP — bisa dipakai saat praktikum',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 16),

              // Tab Switcher (Hitung IP | Bagi Subnet)
              Container(
                height: 44,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedTab = 0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: _selectedTab == 0 ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: _selectedTab == 0
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 4,
                                    )
                                  ]
                                : [],
                          ),
                          child: Center(
                            child: Text(
                              'Hitung IP',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: _selectedTab == 0
                                    ? const Color(0xFF0D67C6)
                                    : Colors.grey,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedTab = 1),
                        child: Container(
                          decoration: BoxDecoration(
                            color: _selectedTab == 1 ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: _selectedTab == 1
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 4,
                                    )
                                  ]
                                : [],
                          ),
                          child: Center(
                            child: Text(
                              'Bagi Subnet',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: _selectedTab == 1
                                    ? const Color(0xFF0D67C6)
                                    : Colors.grey,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Card Input Alamat IP & Prefix
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Alamat IP',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _ipController,
                      keyboardType: TextInputType.datetime,
                      onChanged: (val) => setState(() {}),
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFF0D67C6)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: Color(0xFF0D67C6), width: 2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Pengatur Prefix (- /24 +)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          onPressed: _prefix > 8
                              ? () => setState(() => _prefix--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline, color: Color(0xFF0D67C6)),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          children: [
                            Text(
                              '/$_prefix',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0D67C6),
                              ),
                            ),
                            Text(
                              _calculateNetmask(_prefix),
                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        IconButton(
                          onPressed: _prefix < 30
                              ? () => setState(() => _prefix++)
                              : null,
                          icon: const Icon(Icons.add_circle_outline, color: Color(0xFF0D67C6)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Pilihan Prefix Cepat Chips
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _quickPrefixes.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          int itemPrefix = _quickPrefixes[index];
                          bool isSelected = _prefix == itemPrefix;
                          return ChoiceChip(
                            label: Text('/$itemPrefix'),
                            selected: isSelected,
                            selectedColor: const Color(0xFF0D67C6),
                            labelStyle: TextStyle(
                              color: isSelected ? Colors.white : const Color(0xFF1E293B),
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                            backgroundColor: const Color(0xFFF1F5F9),
                            onSelected: (selected) {
                              if (selected) setState(() => _prefix = itemPrefix);
                            },
                          );
                        },
                      ),
                    ),

                    // Jika Tab "Bagi Subnet" Dipilih
                    if (_selectedTab == 1) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(),
                      ),
                      const Text(
                        'Bagi menjadi berapa subnet?',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [2, 4, 8, 16].map((count) {
                          bool isSel = _subnetDivideCount == count;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2.0),
                              child: OutlinedButton(
                                onPressed: () => setState(() => _subnetDivideCount = count),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: isSel ? const Color(0xFF0D67C6) : Colors.white,
                                  side: BorderSide(
                                    color: isSel ? const Color(0xFF0D67C6) : const Color(0xFFCBD5E1),
                                  ),
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: Text(
                                  '$count subnet',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: isSel ? Colors.white : const Color(0xFF1E293B),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Konten Hasil (Berdasarkan Tab)
              _selectedTab == 0
                  ? _buildTabHitungIPResults()
                  : _buildTabBagiSubnetResults(),
            ],
          ),
        ),
      ),
    );
  }

  // ==================== RESULT: TAB HITUNG IP ====================
  Widget _buildTabHitungIPResults() {
    List<int>? ip = _parseIp(_ipController.text);
    if (ip == null) {
      return const Center(
        child: Text('Format Alamat IP tidak valid', style: TextStyle(color: Colors.red)),
      );
    }

    int ipInt = (ip[0] << 24) | (ip[1] << 16) | (ip[2] << 8) | ip[3];
    int maskInt = _prefix == 0 ? 0 : (0xFFFFFFFF << (32 - _prefix)) & 0xFFFFFFFF;
    int netInt = ipInt & maskInt;
    int bcastInt = netInt | (~maskInt & 0xFFFFFFFF);
    int wildcardInt = ~maskInt & 0xFFFFFFFF;

    int totalHosts = pow(2, 32 - _prefix).toInt() - 2;
    if (totalHosts < 0) totalHosts = 0;

    String ipClass = _getIpClass(ip[0]);
    String netmask = _intToIp(maskInt);
    String wildcard = _intToIp(wildcardInt);
    String network = _intToIp(netInt);
    String broadcast = _intToIp(bcastInt);
    String firstHost = totalHosts > 0 ? _intToIp(netInt + 1) : "-";
    String lastHost = totalHosts > 0 ? _intToIp(bcastInt - 1) : "-";

    return Column(
      children: [
        _buildResultRow('Kelas IP', ipClass),
        _buildResultRow('Subnet Mask', netmask),
        _buildResultRow('Wildcard Mask', wildcard),
        _buildResultRow('Network Address', network),
        _buildResultRow('Broadcast Address', broadcast),
        _buildResultRow('Host Pertama', firstHost),
        _buildResultRow('Host Terakhir', lastHost),
        _buildResultRow('Jumlah Host', '$totalHosts'),

        const SizedBox(height: 16),

        // Card Representasi Biner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Representasi Biner',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _toBinaryString(ipInt, _prefix),
                style: const TextStyle(
                  fontFamily: 'Monospace',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0D67C6),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: const [
                  CircleAvatar(radius: 4, backgroundColor: Color(0xFF0D67C6)),
                  SizedBox(width: 4),
                  Text('Bit network', style: TextStyle(fontSize: 10, color: Colors.grey)),
                  SizedBox(width: 12),
                  CircleAvatar(radius: 4, backgroundColor: Colors.amber),
                  SizedBox(width: 4),
                  Text('Bit host', style: TextStyle(fontSize: 10, color: Colors.grey)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==================== RESULT: TAB BAGI SUBNET ====================
  Widget _buildTabBagiSubnetResults() {
    List<int>? ip = _parseIp(_ipController.text);
    if (ip == null) {
      return const Center(
        child: Text('Format Alamat IP tidak valid', style: TextStyle(color: Colors.red)),
      );
    }

    int additionalBits = (log(_subnetDivideCount) / log(2)).round();
    int newPrefix = _prefix + additionalBits;

    if (newPrefix > 30) {
      return const Center(
        child: Text('Pembagian tidak memungkinkan (Prefix > /30)', style: TextStyle(color: Colors.red)),
      );
    }

    int ipInt = (ip[0] << 24) | (ip[1] << 16) | (ip[2] << 8) | ip[3];
    int baseMaskInt = (0xFFFFFFFF << (32 - _prefix)) & 0xFFFFFFFF;
    int baseNetInt = ipInt & baseMaskInt;

    int newBlockSize = pow(2, 32 - newPrefix).toInt();
    int hostPerSubnet = newBlockSize - 2;

    List<Widget> subnetCards = [];

    for (int i = 0; i < _subnetDivideCount; i++) {
      int currentNet = baseNetInt + (i * newBlockSize);
      int currentBcast = currentNet + newBlockSize - 1;

      String netStr = _intToIp(currentNet);
      String bcastStr = _intToIp(currentBcast);
      String firstHost = _intToIp(currentNet + 1);
      String lastHost = _intToIp(currentBcast - 1);

      subnetCards.add(
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Subnet ${i + 1} · $netStr/$newPrefix',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Color(0xFF0D67C6),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Host: $firstHost – $lastHost',
                style: const TextStyle(fontSize: 12, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 2),
              Text(
                'Broadcast: $bcastStr · $hostPerSubnet host',
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return Column(children: subnetCards);
  }

  // ==================== HELPER WIDGETS & LOGIC ====================
  Widget _buildResultRow(String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          Row(
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => _copyToClipboard(value, label),
                child: const Icon(Icons.copy_rounded, size: 16, color: Color(0xFF0D67C6)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<int>? _parseIp(String text) {
    List<String> parts = text.trim().split('.');
    if (parts.length != 4) return null;
    List<int> res = [];
    for (var p in parts) {
      int? val = int.tryParse(p);
      if (val == null || val < 0 || val > 255) return null;
      res.add(val);
    }
    return res;
  }

  String _intToIp(int val) {
    return "${(val >> 24) & 0xFF}.${(val >> 16) & 0xFF}.${(val >> 8) & 0xFF}.${val & 0xFF}";
  }

  String _calculateNetmask(int prefix) {
    int maskInt = prefix == 0 ? 0 : (0xFFFFFFFF << (32 - prefix)) & 0xFFFFFFFF;
    return _intToIp(maskInt);
  }

  String _getIpClass(int firstOctet) {
    if (firstOctet >= 1 && firstOctet <= 126) return "A";
    if (firstOctet >= 128 && firstOctet <= 191) return "B";
    if (firstOctet >= 192 && firstOctet <= 223) return "C";
    if (firstOctet >= 224 && firstOctet <= 239) return "D (Multicast)";
    return "E";
  }

  String _toBinaryString(int ipInt, int prefix) {
    String binary = ipInt.toRadixString(2).padLeft(32, '0');
    return "${binary.substring(0, 8)} . ${binary.substring(8, 16)} . ${binary.substring(16, 24)} . ${binary.substring(24, 32)}";
  }
}