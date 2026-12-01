import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:syathiby/utils/extension/typography.dart';
import 'package:syathiby/utils/pengingat_absen.dart';
import 'package:toastification/toastification.dart';

import 'pengingat_absen_controller.dart';

/// Kartu pengingat absen di Beranda.
///
/// Muncul selama jendela pengingat berlaku dan hilang sendiri begitu staff
/// absen masuk atau absen pulang.
class BannerPengingatAbsen extends StatelessWidget {
  const BannerPengingatAbsen({
    super.key,
    required this.pengingat,
    this.onTekan,
  });

  final PengingatAbsen pengingat;
  final VoidCallback? onTekan;

  @override
  Widget build(BuildContext context) {
    final warna = pengingat.jenis == JenisPengingatAbsen.masuk
        ? Colors.orange.shade800
        : Colors.red.shade700;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: warna.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.alarm_on_outlined, color: warna),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pengingat.jenis == JenisPengingatAbsen.masuk
                      ? 'Pengingat absen masuk'
                      : 'Pengingat absen pulang',
                  style: context.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: warna,
                  ),
                ),
                const SizedBox(height: 2),
                Text(pengingat.pesan, style: context.bodySmall),
              ],
            ),
          ),
          if (onTekan != null)
            TextButton(
              onPressed: onTekan,
              style: TextButton.styleFrom(foregroundColor: warna),
              child: const Text('Absen'),
            ),
        ],
      ),
    );
  }
}

/// Pemantau pengingat absen untuk seluruh halaman aplikasi.
///
/// Menampilkan notifikasi dalam aplikasi (toast) saat jendela pengingat
/// pertama kali dibuka. Notifikasi ini murni di perangkat: tidak ada push
/// Firebase, jadi kuota Firebase tidak tersentuh.
class PemantauPengingatAbsen extends ConsumerStatefulWidget {
  const PemantauPengingatAbsen({super.key});

  @override
  ConsumerState<PemantauPengingatAbsen> createState() => _PemantauPengingatAbsenState();
}

class _PemantauPengingatAbsenState extends ConsumerState<PemantauPengingatAbsen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(pengingatAbsenProvider.notifier).perbarui();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<PengingatAbsen?>(pengingatAbsenProvider, (sebelum, sesudah) {
      if (sesudah == null) return;
      final notifier = ref.read(pengingatAbsenProvider.notifier);
      if (notifier.sudahDitampilkan(sesudah.jenis)) return;
      toastification.show(
        context: context,
        title: Text(
          sesudah.jenis == JenisPengingatAbsen.masuk
              ? 'Pengingat absen masuk'
              : 'Pengingat absen pulang',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        description: Text(sesudah.pesan),
        autoCloseDuration: const Duration(seconds: 8),
        type: ToastificationType.warning,
        style: ToastificationStyle.flat,
        backgroundColor: Colors.orange.shade800,
        foregroundColor: Colors.white,
      );
    });
    return const SizedBox.shrink();
  }
}
