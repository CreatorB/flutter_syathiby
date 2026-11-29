int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;
int? _intN(dynamic v) => (v == null || '$v'.isEmpty) ? null : (v is num ? v.toInt() : int.tryParse('$v'));
String _str(dynamic v) => v == null ? '' : '$v';
bool _bool(dynamic v) => v == true || v == 1 || '$v' == '1' || '$v' == 'true';
List<Map<String, dynamic>> _list(dynamic v) =>
    (v is List ? v : const []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

/// Satu baris rekap stok pada `kantin/stok.php?act=rekap`.
///
/// Baris bisa berasal dari dua sumber: produk yang masih ada di katalog, atau
/// barang yang sudah keluar tapi produknya sudah tidak aktif. Baris jenis
/// kedua tidak punya katalog sehingga [idProduk] bisa 0 dan tidak bisa
/// dicatat stok fisik maupun dikoreksi.
class KantinStokBaris {
  const KantinStokBaris({
    required this.idProduk,
    required this.kode,
    required this.nama,
    required this.harga,
    required this.jenis,
    required this.sumber,
    required this.namaPenitip,
    required this.hargaSetor,
    required this.stokSistem,
    required this.stokTerkendali,
    required this.stokFisik,
    required this.opnameTanggal,
    required this.selisih,
    required this.keluarQty,
    required this.keluarNilai,
    required this.hakPenitip,
    required this.jmlTransaksi,
    required this.terakhir,
    required this.koreksiMasuk,
    required this.koreksiKeluar,
  });

  final int idProduk;
  final String kode;
  final String nama;
  final int harga;
  final String jenis; // milik | titipan | '' (barang tanpa katalog)
  final String sumber;
  final String namaPenitip;
  final int hargaSetor;

  /// Stok menurut sistem.
  final int stokSistem;

  /// Stok yang sudah pernah dihitung fisik (1 = sudah pernah diopname).
  final int stokTerkendali;

  /// Hasil hitungan fisik terakhir; null bila belum pernah dihitung.
  final int? stokFisik;

  /// Tanggal hitungan fisik terakhir (kosong bila belum pernah).
  final String opnameTanggal;

  /// Selisih fisik - sistem; null bila belum pernah dihitung fisik.
  final int? selisih;

  /// Jumlah unit yang keluar (terjual) pada periode filter.
  final int keluarQty;

  /// Uang masuk dari penjualan unit pada periode filter.
  final int keluarNilai;

  /// Hak penitip dari penjualan pada periode filter.
  final int hakPenitip;

  /// Berapa kali produk ini ikut transaksi pada periode filter.
  final int jmlTransaksi;

  /// Tanggal penjualan terakhir pada periode filter.
  final String terakhir;

  /// Total koreksi barang masuk yang pernah dicatat.
  final int koreksiMasuk;

  /// Total koreksi barang keluar yang pernah dicatat (nilai positif).
  final int koreksiKeluar;

  bool get titipan => jenis == 'titipan';

  /// Produk masih ada di katalog sehingga bisa diopname/koreksi.
  bool get adaKatalog => idProduk > 0;

  /// Sudah ada hitungan fisik sebelumnya.
  bool get adaOpname => stokFisik != null;

  /// Selisih ada dan tidak nol.
  bool get selisihBeda => selisih != null && selisih != 0;

  String get labelJenis {
    if (jenis == 'titipan') {
      return namaPenitip.isEmpty ? 'Titipan' : 'Titipan · $namaPenitip';
    }
    if (jenis.isEmpty) return 'Tanpa katalog';
    return 'Milik';
  }

  factory KantinStokBaris.fromJson(Map<String, dynamic> j) => KantinStokBaris(
        idProduk: _int(j['id_produk']),
        kode: _str(j['kode']),
        nama: _str(j['nama']),
        harga: _int(j['harga']),
        jenis: _str(j['jenis']),
        sumber: _str(j['sumber']),
        namaPenitip: _str(j['nama_penitip']),
        hargaSetor: _int(j['harga_setor']),
        stokSistem: _int(j['stok_sistem']),
        stokTerkendali: _int(j['stok_terkendali']),
        stokFisik: _intN(j['stok_fisik']),
        opnameTanggal: _str(j['opname_tanggal']),
        selisih: _intN(j['selisih']),
        keluarQty: _int(j['keluar_qty']),
        keluarNilai: _int(j['keluar_nilai']),
        hakPenitip: _int(j['hak_penitip']),
        jmlTransaksi: _int(j['jml_transaksi']),
        terakhir: _str(j['terakhir']),
        koreksiMasuk: _int(j['koreksi_masuk']),
        koreksiKeluar: _int(j['koreksi_keluar']),
      );
}

/// Hasil `kantin/stok.php?act=rekap`.
class KantinStokRekap {
  const KantinStokRekap({
    required this.baris,
    required this.dari,
    required this.sampai,
    required this.bolehKoreksi,
  });

  final List<KantinStokBaris> baris;
  final String dari;
  final String sampai;

  /// 1 = akun ini boleh opname/koreksi, 0 = hanya bisa melihat.
  final bool bolehKoreksi;

  factory KantinStokRekap.fromJson(Map<String, dynamic> j) => KantinStokRekap(
        baris: _list(j['rekap']).map(KantinStokBaris.fromJson).toList(),
        dari: _str(j['dari']),
        sampai: _str(j['sampai']),
        bolehKoreksi: _bool(j['boleh_koreksi']),
      );
}

/// Hasil `kantin/stok.php?act=opname`.
class KantinStokOpnameHasil {
  const KantinStokOpnameHasil({
    required this.idProduk,
    required this.stokSistem,
    required this.stokFisik,
    required this.selisih,
  });

  final int idProduk;
  final int stokSistem;
  final int stokFisik;
  final int selisih;

  factory KantinStokOpnameHasil.fromJson(Map<String, dynamic> j) => KantinStokOpnameHasil(
        idProduk: _int(j['id_produk']),
        stokSistem: _int(j['stok_sistem']),
        stokFisik: _int(j['stok_fisik']),
        selisih: _int(j['selisih']),
      );
}

/// Hasil `kantin/stok.php?act=koreksi`.
class KantinStokKoreksiHasil {
  const KantinStokKoreksiHasil({
    required this.idProduk,
    required this.stokSebelum,
    required this.stokSesudah,
  });

  final int idProduk;
  final int stokSebelum;
  final int stokSesudah;

  factory KantinStokKoreksiHasil.fromJson(Map<String, dynamic> j) => KantinStokKoreksiHasil(
        idProduk: _int(j['id_produk']),
        stokSebelum: _int(j['stok_sebelum']),
        stokSesudah: _int(j['stok_sesudah']),
      );
}

/// Satu baris riwayat perubahan stok (`kantin/stok.php?act=log`).
///
/// Riwayat bersifat append-only: koreksi menambah baris baru, tidak pernah
/// mengubah atau menghapus baris lama.
class KantinStokLog {
  const KantinStokLog({
    required this.idLog,
    required this.idProduk,
    required this.namaProduk,
    required this.kode,
    required this.jenis,
    required this.jumlah,
    required this.stokSebelum,
    required this.stokSesudah,
    required this.catatan,
    required this.alasan,
    required this.sumber,
    required this.operator,
    required this.createdAt,
    required this.dieditOleh,
    required this.dieditPada,
  });

  final int idLog;
  final int idProduk;
  final String namaProduk;
  final String kode;

  /// opname | koreksi_masuk | koreksi_keluar | ...
  final String jenis;

  /// Selisih stok (positif = barang masuk, negatif = barang keluar).
  final int jumlah;

  final int stokSebelum;
  final int stokSesudah;
  final String catatan;
  final String alasan;

  /// titipan | opname | koreksi | pembelian
  final String sumber;

  final String operator;
  final String createdAt;
  final String dieditOleh;
  final String dieditPada;

  bool get masuk => jumlah > 0;

  String get labelSumber {
    if (sumber == 'koreksi') {
      return masuk ? 'Koreksi barang masuk' : 'Koreksi barang keluar';
    }
    return switch (sumber) {
      'opname' => 'Opname stok fisik',
      'titipan' => 'Titipan',
      'pembelian' => 'Pembelian',
      _ => jenis.isEmpty ? 'Perubahan stok' : jenis,
    };
  }

  factory KantinStokLog.fromJson(Map<String, dynamic> j) => KantinStokLog(
        idLog: _int(j['id_log']),
        idProduk: _int(j['id_produk']),
        namaProduk: _str(j['nama_produk']),
        kode: _str(j['kode']),
        jenis: _str(j['jenis']),
        jumlah: _int(j['jumlah']),
        stokSebelum: _int(j['stok_sebelum']),
        stokSesudah: _int(j['stok_sesudah']),
        catatan: _str(j['catatan']),
        alasan: _str(j['alasan']),
        sumber: _str(j['sumber']),
        operator: _str(j['operator']),
        createdAt: _str(j['created_at']),
        dieditOleh: _str(j['diedit_oleh']),
        dieditPada: _str(j['diedit_pada']),
      );
}

/// Hasil `kantin/stok.php?act=log`.
class KantinStokLogDaftar {
  const KantinStokLogDaftar(this.log);

  final List<KantinStokLog> log;

  factory KantinStokLogDaftar.fromJson(Map<String, dynamic> j) =>
      KantinStokLogDaftar(_list(j['log']).map(KantinStokLog.fromJson).toList());
}
