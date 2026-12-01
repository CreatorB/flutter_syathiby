import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:syathiby/di/providers.dart';
import 'package:syathiby/presentation/home/fetch_presence_controller.dart';
import 'package:syathiby/utils/pengingat_absen.dart';

final pengingatAbsenProvider =
    NotifierProvider<PengingatAbsenNotifier, PengingatAbsen?>(PengingatAbsenNotifier.new);

/// Pemicu pengingat absen.
///
/// Menilai ulang setiap 30 detik dan setiap kali data kehadiran berubah, jadi
/// pengingat muncul tepat saat jendela waktunya dibuka tanpa perlu push dari
/// server. Tidak ada permintaan jaringan tambahan.
class PengingatAbsenNotifier extends Notifier<PengingatAbsen?> {
  static const _intervalCek = Duration(seconds: 30);

  Timer? _timer;
  String _key = '';

  @override
  PengingatAbsen? build() {
    _key = ref.watch(getCurrentUserProvider)?.key ?? '';
    if (_key.isNotEmpty) {
      ref.watch(fetchPresenceProvider(key: _key));
    }
    _timer?.cancel();
    _timer = Timer.periodic(_intervalCek, (_) => perbarui());
    ref.onDispose(() {
      _timer?.cancel();
      _timer = null;
    });
    return _hitung();
  }

  /// Hitung ulang sekarang; dipakai saat aplikasi kembali aktif.
  void perbarui() {
    final baru = _hitung();
    if (baru?.jenis != state?.jenis || baru?.jam != state?.jam) {
      state = baru;
    }
  }

  /// True kalau pengingat ini sudah pernah ditampilkan hari ini.
  ///
  /// Dipakai supaya pengingat tidak muncul berulang-ulang setiap kali
  /// aplikasi dibuka.
  bool sudahDitampilkan(JenisPengingatAbsen jenis) {
    if (_key.isEmpty) return false;
    final pref = ref.read(sharedPreferencesHelperProvider);
    final hari = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final kunci = 'pengingat_absen_${_key}_${jenis.name}_$hari';
    if (pref.getString(kunci) == '1') return true;
    pref.setString(kunci, '1');
    return false;
  }

  PengingatAbsen? _hitung() {
    if (_key.isEmpty) return null;
    final presence = ref.read(fetchPresenceProvider(key: _key)).valueOrNull;
    if (presence == null) return null;
    return hitungPengingatAbsen(
      jamKerja: presence.workhour,
      perluAbsenMasuk: presence.absen == '1',
      perluAbsenPulang: presence.absen == '0' && presence.absenSelesai != '1',
      sekarang: DateTime.now(),
    );
  }
}
