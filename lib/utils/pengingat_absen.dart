/// Pengingat absen di dalam aplikasi (tanpa push FCM).
///
/// Semua pemeriksaan dijalankan di perangkat: aplikasi sedang dibuka, jadi tidak
/// ada kuota Firebase yang terpakai dan tidak ada data yang dikirim ke server.
///
/// Jendelanya mengikuti jam kerja staff:
///   - masuk: 3 menit sebelum sampai 3 menit setelah jam absen masuk, selama
///     staff belum absen masuk.
///   - pulang: 3 menit setelah jam absen pulang, selama staff sudah absen masuk
///     tapi belum absen pulang.
library;

enum JenisPengingatAbsen { masuk, pulang }

/// Pengingat absen yang sedang berlaku.
class PengingatAbsen {
  const PengingatAbsen({
    required this.jenis,
    required this.jam,
    required this.pesan,
    required this.berakhir,
  });

  final JenisPengingatAbsen jenis;

  /// Jam absen yang relevan, mis. "08:00".
  final String jam;

  /// Pesan siap tampil untuk staff.
  final String pesan;

  /// Akhir jendela pengingat.
  final DateTime berakhir;
}

/// Jam kerja staff "08:00 s/d 16:00" -> menit dari tengah malam.
///
/// Shift yang melewati tengah malam (mis. 22:00 s/d 07:00) mengembalikan
/// [selesai] lebih besar dari 1440.
({int mulai, int selesai})? parseJamKerja(String? jamKerja) {
  if (jamKerja == null) return null;
  final bagian = jamKerja.split('s/d');
  if (bagian.length != 2) return null;
  final mulai = _menitDariJam(bagian[0]);
  final selesai = _menitDariJam(bagian[1]);
  if (mulai == null || selesai == null) return null;
  return (mulai: mulai, selesai: selesai <= mulai ? selesai + 1440 : selesai);
}

int? _menitDariJam(String teks) {
  final potong = teks.trim().split(':');
  if (potong.length != 2) return null;
  final jam = int.tryParse(potong[0].trim());
  final menit = int.tryParse(potong[1].trim());
  if (jam == null || menit == null) return null;
  if (jam < 0 || jam > 23 || menit < 0 || menit > 59) return null;
  return jam * 60 + menit;
}

/// Menit dari tengah malam -> "HH:MM".
String formatJamDariMenit(int menit) {
  final jam = (menit ~/ 60) % 24;
  return '${jam.toString().padLeft(2, '0')}:${(menit % 60).toString().padLeft(2, '0')}';
}

/// Pengingat yang berlaku pada [sekarang], atau null kalau tidak ada.
PengingatAbsen? hitungPengingatAbsen({
  required String? jamKerja,
  required bool perluAbsenMasuk,
  required bool perluAbsenPulang,
  required DateTime sekarang,
  int jedaMenit = 3,
}) {
  if (!perluAbsenMasuk && !perluAbsenPulang) return null;
  final parse = parseJamKerja(jamKerja);
  if (parse == null) return null;
  final menitSekarang = sekarang.hour * 60 + sekarang.minute + sekarang.second / 60;

  if (perluAbsenMasuk) {
    final mulai = parse.mulai;
    if (menitSekarang >= mulai - jedaMenit && menitSekarang <= mulai + jedaMenit) {
      final jamMasuk = formatJamDariMenit(mulai);
      final sudahLewat = menitSekarang >= mulai;
      return PengingatAbsen(
        jenis: JenisPengingatAbsen.masuk,
        jam: jamMasuk,
        pesan: sudahLewat
            ? 'Absen masuk sudah dibuka pukul $jamMasuk, jangan sampai lupa absen.'
            : 'Absen masuk dibuka pukul $jamMasuk. Absen sekarang supaya tidak telat.',
        berakhir: DateTime(
          sekarang.year,
          sekarang.month,
          sekarang.day,
          sekarang.hour,
          sekarang.minute,
        ).add(Duration(minutes: jedaMenit)),
      );
    }
  }

  if (perluAbsenPulang) {
    final selesai = parse.selesai % 1440;
    if (menitSekarang >= selesai && menitSekarang <= selesai + jedaMenit) {
      final jamPulang = formatJamDariMenit(selesai);
      return PengingatAbsen(
        jenis: JenisPengingatAbsen.pulang,
        jam: jamPulang,
        pesan: 'Jam absen pulang pukul $jamPulang sudah lewat. Absen pulang sekarang.',
        berakhir: DateTime(
          sekarang.year,
          sekarang.month,
          sekarang.day,
          sekarang.hour,
          sekarang.minute,
        ).add(Duration(minutes: jedaMenit)),
      );
    }
  }

  return null;
}

/// Jadwal notifikasi perangkat untuk pengingat absen.
class JadwalNotifikasiAbsen {
  const JadwalNotifikasiAbsen({
    this.masuk,
    this.pulang,
    this.jamMasuk,
    this.jamPulang,
  });

  /// Kapan notifikasi "absen masuk" ditembakkan.
  final DateTime? masuk;

  /// Kapan notifikasi "absen pulang" ditembakkan.
  final DateTime? pulang;

  /// Jam absen masuk, mis. "08:00".
  final String? jamMasuk;

  /// Jam absen pulang, mis. "16:00".
  final String? jamPulang;

  bool get kosong => masuk == null && pulang == null;
}

/// Hitung kapan notifikasi perangkat harus ditembakkan.
///
/// Notifikasi "absen masuk" dijadwalkan 3 menit setelah jam absen masuk (staff yang
/// belum absen), notifikasi "absen pulang" 3 menit setelah jam absen pulang. Kalau
/// waktunya hari ini sudah lewat, dijadwalkan ke hari berikutnya supaya pengingat
/// tetap berjalan.
JadwalNotifikasiAbsen hitungJadwalNotifikasiAbsen({
  required String? jamKerja,
  required bool perluAbsenMasuk,
  required bool perluAbsenPulang,
  required DateTime sekarang,
  int jedaMasukMenit = 3,
  int jedaPulangMenit = 3,
}) {
  final parse = parseJamKerja(jamKerja);
  if (parse == null) return const JadwalNotifikasiAbsen();

  DateTime? masuk;
  DateTime? pulang;
  String? jamMasuk;
  String? jamPulang;

  if (perluAbsenMasuk) {
    jamMasuk = formatJamDariMenit(parse.mulai);
    masuk = _occurrenceBerikutnya(
      (parse.mulai + jedaMasukMenit) % 1440,
      sekarang,
    );
  }

  if (perluAbsenPulang) {
    jamPulang = formatJamDariMenit(parse.selesai % 1440);
    pulang = _occurrenceBerikutnya(
      (parse.selesai % 1440 + jedaPulangMenit) % 1440,
      sekarang,
    );
  }

  return JadwalNotifikasiAbsen(
    masuk: masuk,
    pulang: pulang,
    jamMasuk: jamMasuk,
    jamPulang: jamPulang,
  );
}

DateTime _occurrenceBerikutnya(int menitDariMidnight, DateTime sekarang) {
  final kandidat = DateTime(
    sekarang.year,
    sekarang.month,
    sekarang.day,
  ).add(Duration(minutes: menitDariMidnight));
  if (kandidat.isAfter(sekarang)) return kandidat;
  return kandidat.add(const Duration(days: 1));
}
