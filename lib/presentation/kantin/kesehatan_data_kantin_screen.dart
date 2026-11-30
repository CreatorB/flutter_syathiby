import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:syathiby/di/providers.dart';
import 'package:syathiby/models/kantin/kantin_kesehatan_models.dart';
import 'package:syathiby/models/kantin/kantin_repository.dart';
import 'package:syathiby/models/kantin/kantin_stok_repository.dart';
import 'package:syathiby/utils/extension/color.dart';
import 'package:syathiby/utils/extension/typography.dart';

import 'kantin_widgets.dart';
import 'stok_rekonsiliasi_screen.dart';

/// Kesehatan data kantin: ringkasan temuan yang tidak cocok atau mencurigakan.
///
/// Semua pemeriksaan dijalankan di server dan hanya membaca data. Tap salah
/// satu jenis temuan untuk melihat rinciannya; tap temuan yang punya produk
/// untuk membuka riwayat stok produk itu.
class KesehatanDataKantinScreen extends HookConsumerWidget {
  const KesehatanDataKantinScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = '${ref.watch(getCurrentUserProvider)?.key}';
    return Scaffold(
      appBar: AppBar(title: const Text('Kesehatan Data Kantin')),
      body: KesehatanDataKantinBody(keySesi: key),
    );
  }
}

/// Isi layar kesehatan data kantin.
class KesehatanDataKantinBody extends HookConsumerWidget {
  const KesehatanDataKantinBody({super.key, required this.keySesi});

  final String keySesi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fmt = DateFormat('yyyy-MM-dd');
    final hariIni = DateTime.now();
    final dari = useState(hariIni.subtract(const Duration(days: 29)));
    final sampai = useState(hariIni);
    final rentang = useState('30');
    final jenisDipilih = useState<String?>(null);

    final param = (
      key: keySesi,
      dari: fmt.format(dari.value),
      sampai: fmt.format(sampai.value),
    );
    final data = ref.watch(kantinStokKesehatanProvider(param));

    void setRentang(String nilai) {
      rentang.value = nilai;
      if (nilai == 'today') {
        dari.value = hariIni;
        sampai.value = hariIni;
      } else if (nilai == '7') {
        dari.value = hariIni.subtract(const Duration(days: 6));
        sampai.value = hariIni;
      } else {
        dari.value = hariIni.subtract(const Duration(days: 29));
        sampai.value = hariIni;
      }
      jenisDipilih.value = null;
    }

    Future<void> pilihRentang() async {
      final r = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2025),
        lastDate: hariIni,
        initialDateRange: DateTimeRange(start: dari.value, end: sampai.value),
      );
      if (r == null) return;
      dari.value = r.start;
      sampai.value = r.end;
      rentang.value = 'custom';
      jenisDipilih.value = null;
    }

    void bukaLog(KantinKesehatanItem i) {
      if (i.idProduk <= 0) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => StokLogScreen(keySesi: keySesi, idProduk: i.idProduk, namaProduk: i.nama),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: pilihRentang,
              icon: const Icon(Icons.date_range),
              label: Text('${fmt.format(dari.value)}  s/d  ${fmt.format(sampai.value)}'),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
          child: Wrap(
            spacing: 6,
            children: [
              ChoiceChip(
                label: const Text('Hari ini'),
                selected: rentang.value == 'today',
                onSelected: (_) => setRentang('today'),
              ),
              ChoiceChip(
                label: const Text('7 hari'),
                selected: rentang.value == '7',
                onSelected: (_) => setRentang('7'),
              ),
              ChoiceChip(
                label: const Text('30 hari'),
                selected: rentang.value == '30',
                onSelected: (_) => setRentang('30'),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => ref.refresh(kantinStokKesehatanProvider(param).future),
            child: data.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => KantinPesan(ikon: Icons.lock_outline, teks: kantinPesanError(e)),
              data: (k) {
                final terpilih = jenisDipilih.value;
                if (terpilih != null) {
                  final rincian = k.itemOf(terpilih);
                  final judul = k.ringkasan.firstWhere(
                    (r) => r.kode == terpilih,
                    orElse: () => KantinKesehatanRingkas(
                      kode: terpilih,
                      label: terpilih,
                      level: 'sedang',
                      jumlah: rincian.length,
                    ),
                  );
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => jenisDipilih.value = null,
                            icon: const Icon(Icons.arrow_back),
                            tooltip: 'Kembali ke ringkasan',
                          ),
                          Expanded(
                            child: Text(
                              judul.label,
                              style: context.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Text('${rincian.length} temuan', style: context.bodySmall),
                        ],
                      ),
                      if (rincian.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 24),
                          child: KantinPesan(ikon: Icons.check_circle_outline, teks: 'Tidak ada temuan.'),
                        )
                      else
                        for (final i in rincian) _KartuTemuan(item: i, onLog: () => bukaLog(i)),
                    ],
                  );
                }

                if (k.aman) {
                  return const KantinPesan(
                    ikon: Icons.verified_outlined,
                    teks: 'Data kantin pada periode ini tidak ada yang tidak cocok.',
                  );
                }

                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                  children: [
                    _KartuStatus(kesehatan: k),
                    const SizedBox(height: 10),
                    for (final r in k.ringkasan)
                      if (r.jumlah > 0)
                        _KartuJenis(ringkas: r, onTap: () => jenisDipilih.value = r.kode),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Kartu ringkasan kondisi data kantin.
class _KartuStatus extends StatelessWidget {
  const _KartuStatus({required this.kesehatan});

  final KantinKesehatan kesehatan;

  @override
  Widget build(BuildContext context) {
    final warna = switch (kesehatan.status) {
      'bermasalah' => Colors.red,
      'perhatian' => Colors.orange.shade800,
      _ => context.colorPrimary,
    };
    final label = switch (kesehatan.status) {
      'bermasalah' => 'Perlu ditinjau',
      'perhatian' => 'Perhatian',
      _ => 'Aman',
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: warna.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.bodyMedium?.copyWith(fontWeight: FontWeight.bold, color: warna)),
          const SizedBox(height: 2),
          Text('${kesehatan.total} temuan', style: context.bodyMedium?.copyWith(fontSize: 20)),
          Text('Periode ${kesehatan.dari} s/d ${kesehatan.sampai}', style: context.bodySmall),
        ],
      ),
    );
  }
}

/// Kartu satu jenis temuan; diklik untuk melihat rinciannya.
class _KartuJenis extends StatelessWidget {
  const _KartuJenis({required this.ringkas, required this.onTap});

  final KantinKesehatanRingkas ringkas;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final warna = ringkas.level == 'tinggi' ? Colors.red : Colors.orange.shade800;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: warna.withValues(alpha: 0.15),
          child: Text(
            '${ringkas.jumlah}',
            style: context.bodyMedium?.copyWith(color: warna, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(ringkas.label, style: context.bodyMedium),
        subtitle: Text(
          ringkas.level == 'tinggi' ? 'Tidak sinkron' : 'Perlu ditinjau',
          style: context.bodySmall,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

/// Kartu satu temuan; diklik untuk membuka riwayat log produknya.
class _KartuTemuan extends StatelessWidget {
  const _KartuTemuan({required this.item, required this.onLog});

  final KantinKesehatanItem item;
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) {
    final warna = item.level == 'tinggi' ? Colors.red : Colors.orange.shade800;
    final adaLog = item.idProduk > 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(Icons.report_problem_outlined, color: warna),
        title: Text(
          item.nama.isEmpty ? item.keterangan : item.nama,
          style: context.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.keterangan, style: context.bodySmall),
            if (item.tanggal.isNotEmpty) Text(item.tanggal, style: context.bodySmall),
            if (adaLog)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Buka riwayat stok',
                  style: context.bodySmall?.copyWith(color: context.colorPrimary),
                ),
              ),
          ],
        ),
        isThreeLine: true,
        onTap: adaLog ? onLog : null,
      ),
    );
  }
}
