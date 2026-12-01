import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'pengingat_absen.dart';

/// Notifikasi perangkat untuk pengingat absen.
///
/// Notifikasi ini dijadwalkan di perangkat (AlarmManager Android), jadi tidak
/// memakai push Firebase sama sekali dan kuota Firebase tidak tersentuh.
/// Notifikasi tetap muncul walau aplikasi ditutup.
class NotifikasiAbsen {
  static const int idMasuk = 8101;
  static const int idPulang = 8102;
  static const String channelId = 'pengingat_absen';
  static const String channelName = 'Pengingat Absen';

  static bool _zonaSudahDisiapkan = false;
  static bool _channelSudahDisiapkan = false;

  static Future<void> siapkanZonaWaktu() async {
    if (_zonaSudahDisiapkan) return;
    _zonaSudahDisiapkan = true;
    if (kIsWeb) return;
    tz_data.initializeTimeZones();
    final offset = DateTime.now().timeZoneOffset.inMinutes;
    if (offset % 60 == 0) {
      final jam = offset ~/ 60;
      try {
        tz.setLocalLocation(tz.getLocation('Etc/GMT${jam >= 0 ? '-' : '+'}${jam.abs()}'));
        return;
      } catch (_) {}
    }
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
  }

  /// Minta izin notifikasi (Android 13+). Balasan true kalau diizinkan.
  static Future<bool> mintaIzinNotifikasi() async {
    if (kIsWeb) return false;
    await siapkanZonaWaktu();
    final android = FlutterLocalNotificationsPlugin()
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final diberikan = await android?.requestNotificationsPermission();
    return diberikan ?? false;
  }

  /// True kalau perangkat boleh menjadwalkan alarm tepat waktu.
  static Future<bool> bolehAlarmTepat() async {
    if (kIsWeb) return false;
    final android = FlutterLocalNotificationsPlugin()
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.canScheduleExactNotifications() ?? false;
  }

  /// Jadwalkan notifikasi pengingat absen sesuai [jadwal].
  ///
  /// Notifikasi yang tidak lagi perlu (staff sudah absen) dibatalkan.
  static Future<void> jadwalkan(JadwalNotifikasiAbsen jadwal) async {
    if (kIsWeb) return;
    await siapkanZonaWaktu();
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.cancel(idMasuk);
    await plugin.cancel(idPulang);
    if (jadwal.kosong) return;

    final mode = await bolehAlarmTepat()
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    if (jadwal.masuk != null) {
      await _jadwal(
        plugin,
        idMasuk,
        'Pengingat absen masuk',
        'Jam absen masuk pukul ${jadwal.jamMasuk} sudah lewat. Absen sekarang supaya tidak telat.',
        jadwal.masuk!,
        mode,
      );
    }

    if (jadwal.pulang != null) {
      await _jadwal(
        plugin,
        idPulang,
        'Pengingat absen pulang',
        'Jam absen pulang pukul ${jadwal.jamPulang} sudah lewat. Absen pulang sekarang.',
        jadwal.pulang!,
        mode,
      );
    }
  }

  /// Batalkan semua notifikasi pengingat absen.
  static Future<void> batalkanSemua() async {
    if (kIsWeb) return;
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.cancel(idMasuk);
    await plugin.cancel(idPulang);
  }

  static Future<void> _jadwal(
    FlutterLocalNotificationsPlugin plugin,
    int id,
    String judul,
    String pesan,
    DateTime waktu,
    AndroidScheduleMode mode,
  ) async {
    await plugin.zonedSchedule(
      id,
      judul,
      pesan,
      tz.TZDateTime.from(waktu, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          color: Color(0xFF1B5E20),
        ),
      ),
      androidScheduleMode: mode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  /// Siapkan channel notifikasi "Pengingat Absen".
  static Future<void> siapkanChannel() async {
    if (kIsWeb || _channelSudahDisiapkan) return;
    _channelSudahDisiapkan = true;
    final android = FlutterLocalNotificationsPlugin()
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        channelId,
        channelName,
        description: 'Pengingat absen masuk dan absen pulang untuk staff.',
        importance: Importance.max,
      ),
    );
  }
}
