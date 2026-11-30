/// Model kesehatan data kantin: ringkasan temuan dan daftar temuannya.
///
/// Sumber: `kantin/stok.php?act=kesehatan`. Semua pemeriksaan di server hanya
/// membaca data; tidak ada yang mengubah stok.
library;

int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;
String _str(dynamic v) => v == null ? '' : '$v';
List<Map<String, dynamic>> _list(dynamic v) =>
    (v is List ? v : const []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

/// Jumlah temuan untuk satu jenis pemeriksaan.
class KantinKesehatanRingkas {
  const KantinKesehatanRingkas({
    required this.kode,
    required this.label,
    required this.level,
    required this.jumlah,
  });

  final String kode;
  final String label;

  /// `tinggi` = tidak sinkron, `sedang` = perlu ditinjau.
  final String level;
  final int jumlah;

  factory KantinKesehatanRingkas.fromJson(Map<String, dynamic> j) => KantinKesehatanRingkas(
        kode: _str(j['kode']),
        label: _str(j['label']),
        level: _str(j['level']),
        jumlah: _int(j['jumlah']),
      );
}

/// Satu temuan: data yang tidak cocok atau mencurigakan.
class KantinKesehatanItem {
  const KantinKesehatanItem({
    required this.kode,
    required this.level,
    required this.idProduk,
    required this.kodeProduk,
    required this.nama,
    required this.keterangan,
    required this.tanggal,
    required this.nilai,
  });

  final String kode;
  final String level;
  final int idProduk;
  final String kodeProduk;
  final String nama;
  final String keterangan;
  final String tanggal;
  final String nilai;

  factory KantinKesehatanItem.fromJson(Map<String, dynamic> j) => KantinKesehatanItem(
        kode: _str(j['kode']),
        level: _str(j['level']),
        idProduk: _int(j['id_produk']),
        kodeProduk: _str(j['kode_produk']),
        nama: _str(j['nama']),
        keterangan: _str(j['keterangan']),
        tanggal: _str(j['tanggal']),
        nilai: _str(j['nilai']),
      );
}

/// Ringkasan kesehatan data kantin untuk satu periode.
class KantinKesehatan {
  const KantinKesehatan({
    required this.dari,
    required this.sampai,
    required this.status,
    required this.total,
    required this.ringkasan,
    required this.item,
  });

  final String dari;
  final String sampai;

  /// `aman` | `perhatian` | `bermasalah`.
  final String status;
  final int total;
  final List<KantinKesehatanRingkas> ringkasan;
  final List<KantinKesehatanItem> item;

  bool get aman => status == 'aman';

  /// Temuan untuk satu jenis pemeriksaan.
  List<KantinKesehatanItem> itemOf(String kode) =>
      item.where((i) => i.kode == kode).toList();

  factory KantinKesehatan.fromJson(Map<String, dynamic> j) => KantinKesehatan(
        dari: _str(j['dari']),
        sampai: _str(j['sampai']),
        status: _str(j['status']),
        total: _int(j['total']),
        ringkasan: _list(j['ringkasan'])
            .map(KantinKesehatanRingkas.fromJson)
            .toList(),
        item: _list(j['item']).map(KantinKesehatanItem.fromJson).toList(),
      );
}
