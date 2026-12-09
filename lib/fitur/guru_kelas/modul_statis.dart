/// Daftar 10 modul untuk guru. Guru tidak boleh GET /modul (khusus siswa),
/// jadi judulnya ditulis di sini. ID modul di web sama dengan nomornya.
class ModulStatis {
  final int nomor;
  final String judul;

  const ModulStatis(this.nomor, this.judul);

  int get id => nomor;
}

const daftarModulStatis = <ModulStatis>[
  ModulStatis(1, 'Penguatan IP address dan Cisco dasar'),
  ModulStatis(2, 'VLAN, DHCP, VLSM, dan static route'),
  ModulStatis(3, 'MikroTik dan Winbox'),
  ModulStatis(4, 'Wajanbolic dan link wireless Point-to-Point'),
  ModulStatis(5, 'Konfigurasi dan pengujian VLAN pada MikroTik'),
  ModulStatis(6, 'Proxy server, manajemen bandwidth, dan load balancing pada MikroTik'),
  ModulStatis(7, 'Routing statis dan dinamis pada MikroTik'),
  ModulStatis(8, 'NAT dan internet gateway pada MikroTik'),
  ModulStatis(9, 'Perencanaan jaringan dan topologi'),
  ModulStatis(10, 'Evaluasi rancangan topologi, pemanfaatan AI, dan dokumentasi digital'),
];
