import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:syathiby/di/providers.dart';
import 'package:syathiby/models/kantin/kantin_repository.dart';
import 'package:syathiby/models/kantin/kantin_stok_models.dart';
import 'package:syathiby/models/kantin/kantin_stok_repository.dart';
import 'package:syathiby/utils/extension/color.dart';
import 'package:syathiby/utils/extension/typography.dart';

import 'kantin_widgets.dart';

/// Rekonsiliasi stok kantin.
///
/// Menampilkan berapa unit tiap produk yang keluar pada periode filter, uang
/// yang masuk, dan membandingkan stok sistem dengan hitungan fisik terakhir.
/// Admin bisa mencatat stok fisik (opname) dan mengoreksi barang masuk/keluar
/// -- setiap perubahan ditulis sebagai baris riwayat baru, riwayat lama tidak
/// pernah diubah. Hak koreksi ditentukan server (`boleh_koreksi`).
class StokRekonsiliasiScreen extends HookConsumerWidget {
  const StokRekonsiliasiScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = '${ref.watch(getCurrentUserProvider)?.key}';
    return Scaffold(
      appBar: AppBar(title: const Text('Rekonsiliasi Stok')),
      body: StokRekonsiliasiBody(keySesi: key),
    );
  }
}

/// Isi tab "Stok" di modul Kantin (tanpa Scaffold, jadi bisa dipakai di dalam
/// tab dan di route terpisah).
class StokRekonsiliasiBody extends HookConsumerWidget {
  const StokRekonsiliasiBody({super.key, required this.keySesi});

  final String keySesi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fmt = DateFormat('yyyy-MM-dd');
    final hariIni = DateTime.now();
    final dari = useState(hariIni);
    final sampai = useState(hariIni);
    final rentang = useState('today');
    final cari = useState('');
    final cariKirim = useState('');
    final pesan = useState<String?>(null);

    final param = (
      key: keySesi,
      dari: fmt.format(dari.value),
      sampai: fmt.format(sampai.value),
      cari: cariKirim.value,
    );
    final data = ref.watch(kantinStokRekapProvider(param));

    void segarkan() => ref.invalidate(kantinStokRekapProvider(param));

    void setRentang(String nilai) {
      rentang.value = nilai;
      if (nilai == '7') {
        dari.value = hariIni.subtract(const Duration(days: 6));
        sampai.value = hariIni;
      } else if (nilai == '30') {
        dari.value = hariIni.subtract(const Duration(days: 29));
        sampai.value = hariIni;
      } else {
        dari.value = hariIni;
        sampai.value = hariIni;
      }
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
    }

    Future<void> catatFisik(KantinStokBaris b) async {
      final hasil = await showDialog<KantinStokOpnameHasil>(
        context: context,
        builder: (_) => _DialogOpname(keySesi: keySesi, baris: b),
      );
      if (hasil == null) return;
      segarkan();
      pesan.value = 'Stok fisik ${b.nama} dicatat: ${hasil.stokFisik} (selisih ${hasil.selisih}).';
    }

    Future<void> koreksi(KantinStokBaris b) async {
      final hasil = await showDialog<KantinStokKoreksiHasil>(
        context: context,
        builder: (_) => _DialogKoreksi(keySesi: keySesi, baris: b),
      );
      if (hasil == null) return;
      segarkan();
      pesan.value = 'Koreksi ${b.nama} dicatat: stok ${hasil.stokSebelum} -> ${hasil.stokSesudah}.';
    }

    void bukaLog(KantinStokBaris b) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => StokLogScreen(keySesi: keySesi, idProduk: b.idProduk, namaProduk: b.nama),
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
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Cari nama atau kode produk',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            textInputAction: TextInputAction.search,
            onChanged: (v) {
              cari.value = v.trim().toLowerCase();
              if (v.trim().isEmpty) cariKirim.value = '';
            },
            onSubmitted: (v) => cariKirim.value = v.trim(),
          ),
        ),
        if (pesan.value != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: KantinBanner(teks: pesan.value!),
          ),
        if (data.valueOrNull?.bolehKoreksi == false)
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: KantinBanner(
              teks: 'Hanya tim keuangan yang boleh mencatat stok fisik dan mengoreksi stok.',
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => ref.refresh(kantinStokRekapProvider(param).future),
            child: data.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => KantinPesan(ikon: Icons.lock_outline, teks: kantinPesanError(e)),
              data: (r) {
                if (r.baris.isEmpty) {
                  return const KantinPesan(
                    ikon: Icons.inventory_2_outlined,
                    teks: 'Belum ada produk kantin yang bisa direkonsiliasi.',
                  );
                }
                final daftar = r.baris
                    .where((b) =>
                        cari.value.isEmpty ||
                        b.nama.toLowerCase().contains(cari.value) ||
                        b.kode.toLowerCase().contains(cari.value))
                    .toList();
                if (daftar.isEmpty) {
                  return const KantinPesan(
                    ikon: Icons.search_off,
                    teks: 'Produk tidak ditemukan.',
                  );
                }
                return ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                  itemCount: daftar.length + 1,
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return _KartuRingkasan(rekap: r, daftar: daftar);
                    }
                    final b = daftar[i - 1];
                    return _KartuStok(
                      baris: b,
                      bolehKoreksi: r.bolehKoreksi,
                      onOpname: () => catatFisik(b),
                      onKoreksi: () => koreksi(b),
                      onLog: () => bukaLog(b),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Ringkasan periode: berapa produk, berapa unit keluar, dan uang masuk.
class _KartuRingkasan extends StatelessWidget {
  const _KartuRingkasan({required this.rekap, required this.daftar});

  final KantinStokRekap rekap;
  final List<KantinStokBaris> daftar;

  @override
  Widget build(BuildContext context) {
    final totalQty = daftar.fold<int>(0, (a, b) => a + b.keluarQty);
    final totalNilai = daftar.fold<int>(0, (a, b) => a + b.keluarNilai);
    final jumlahSelisih = daftar.where((b) => b.selisihBeda).length;
    return Card(
      color: context.colorPrimary.withValues(alpha: 0.06),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Rekonsiliasi Stok',
                    style: context.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                Text('${rekap.dari} - ${rekap.sampai}', style: context.bodySmall),
              ],
            ),
            const Divider(height: 16),
            BarisNilai('Produk', '${daftar.length}'),
            BarisNilai('Barang keluar', '$totalQty pcs'),
            BarisNilai('Uang masuk', rp(totalNilai), tebal: true),
            if (jumlahSelisih > 0)
              BarisNilai(
                'Stok fisik beda',
                '$jumlahSelisih produk',
                warna: Colors.orange.shade800,
              ),
          ],
        ),
      ),
    );
  }
}

/// Kartu satu produk: penjualan, stok sistem, stok fisik, dan selisihnya.
class _KartuStok extends StatelessWidget {
  const _KartuStok({
    required this.baris,
    required this.bolehKoreksi,
    required this.onOpname,
    required this.onKoreksi,
    required this.onLog,
  });

  final KantinStokBaris baris;
  final bool bolehKoreksi;
  final VoidCallback onOpname;
  final VoidCallback onKoreksi;
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) {
    final b = baris;
    final bolehTulis = bolehKoreksi && b.adaKatalog;
    final Color? warnaSelisih;
    if (b.selisih == null) {
      warnaSelisih = null;
    } else if (b.selisih == 0) {
      warnaSelisih = Colors.green.shade700;
    } else {
      warnaSelisih = b.selisih! < 0 ? Colors.red : Colors.orange.shade800;
    }
    return Card(
      margin: const EdgeInsets.only(top: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    b.nama,
                    style: context.bodyMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                Text(rp(b.harga), style: context.bodyMedium),
              ],
            ),
            Text(
              [
                b.labelJenis,
                if (b.kode.isNotEmpty) b.kode,
              ].join(' · '),
              style: context.bodySmall,
            ),
            if (b.terakhir.isNotEmpty)
              Text('Penjualan terakhir ${b.terakhir}', style: context.bodySmall),
            const SizedBox(height: 6),
            BarisNilai('Terjual', '${b.keluarQty} pcs · ${b.jmlTransaksi} transaksi'),
            BarisNilai('Uang masuk', rp(b.keluarNilai)),
            if (b.titipan) ...[
              BarisNilai('Harga setor', rp(b.hargaSetor)),
              BarisNilai('Hak penitip', rp(b.hakPenitip)),
            ],
            BarisNilai(
              'Stok sistem',
              b.stokTerkendali > 0 ? '${b.stokSistem}' : '${b.stokSistem} (belum diverifikasi)',
            ),
            BarisNilai(
              'Stok fisik',
              b.stokFisik == null ? 'belum dicatat' : '${b.stokFisik}',
            ),
            if (b.opnameTanggal.isNotEmpty)
              Text('Opname terakhir ${b.opnameTanggal}', style: context.bodySmall),
            BarisNilai(
              'Selisih',
              b.selisih == null ? '-' : '${b.selisih}',
              tebal: b.selisihBeda,
              warna: warnaSelisih,
            ),
            if (b.koreksiMasuk > 0 || b.koreksiKeluar > 0)
              Text(
                'Koreksi: masuk ${b.koreksiMasuk} · keluar ${b.koreksiKeluar}',
                style: context.bodySmall,
              ),
            if (!b.adaKatalog)
              Text(
                'Produk ini tidak ada di katalog, jadi stoknya tidak bisa dicatat.',
                style: context.bodySmall?.copyWith(color: Colors.orange.shade800),
              ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (bolehTulis)
                  OutlinedButton.icon(
                    onPressed: onOpname,
                    icon: const Icon(Icons.inventory_2_outlined, size: 18),
                    label: const Text('Catat Stok Fisik'),
                  ),
                if (bolehTulis)
                  OutlinedButton.icon(
                    onPressed: onKoreksi,
                    icon: const Icon(Icons.tune, size: 18),
                    label: const Text('Koreksi'),
                  ),
                TextButton.icon(
                  onPressed: onLog,
                  icon: const Icon(Icons.history, size: 18),
                  label: const Text('Riwayat'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Dialog catat stok fisik (opname).
class _DialogOpname extends ConsumerStatefulWidget {
  const _DialogOpname({required this.keySesi, required this.baris});

  final String keySesi;
  final KantinStokBaris baris;

  @override
  ConsumerState<_DialogOpname> createState() => _DialogOpnameState();
}

class _DialogOpnameState extends ConsumerState<_DialogOpname> {
  final _jumlah = TextEditingController();
  final _catatan = TextEditingController();
  String? _galat;
  bool _sibuk = false;

  @override
  void initState() {
    super.initState();
    _jumlah.text = widget.baris.stokFisik?.toString() ?? '';
  }

  @override
  void dispose() {
    _jumlah.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final n = int.tryParse(_jumlah.text.trim());
    if (n == null) {
      setState(() => _galat = 'Jumlah stok fisik harus berupa angka.');
      return;
    }
    if (n < 0) {
      setState(() => _galat = 'Stok fisik tidak boleh negatif.');
      return;
    }
    setState(() {
      _sibuk = true;
      _galat = null;
    });
    try {
      final res = await kantinStokOpname(
        ref,
        key: widget.keySesi,
        idProduk: widget.baris.idProduk,
        stokFisik: n,
        catatan: _catatan.text.trim(),
      );
      if (mounted) Navigator.pop(context, res);
    } catch (e) {
      setState(() {
        _sibuk = false;
        _galat = kantinPesanError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.baris;
    return AlertDialog(
      title: const Text('Catat Stok Fisik'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(b.nama, style: context.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
            Text('Harga ${rp(b.harga)} · stok sistem ${b.stokSistem}', style: context.bodySmall),
            const SizedBox(height: 8),
            TextField(
              controller: _jumlah,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Jumlah stok fisik',
                helperText: 'Jumlah barang yang benar-benar ada di rak.',
              ),
            ),
            TextField(
              controller: _catatan,
              decoration: const InputDecoration(labelText: 'Catatan (opsional)'),
            ),
            if (_galat != null) KantinBanner(teks: _galat!, jenis: JenisBanner.merah),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _sibuk ? null : () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(onPressed: _sibuk ? null : _simpan, child: const Text('Simpan')),
      ],
    );
  }
}

/// Dialog koreksi barang masuk/keluar. Alasan wajib diisi.
class _DialogKoreksi extends ConsumerStatefulWidget {
  const _DialogKoreksi({required this.keySesi, required this.baris});

  final String keySesi;
  final KantinStokBaris baris;

  @override
  ConsumerState<_DialogKoreksi> createState() => _DialogKoreksiState();
}

class _DialogKoreksiState extends ConsumerState<_DialogKoreksi> {
  final _jumlah = TextEditingController();
  final _alasan = TextEditingController();
  String _arah = 'masuk';
  String? _galat;
  bool _sibuk = false;

  @override
  void dispose() {
    _jumlah.dispose();
    _alasan.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final n = int.tryParse(_jumlah.text.trim());
    if (n == null || n <= 0) {
      setState(() => _galat = 'Jumlah harus lebih dari 0.');
      return;
    }
    if (_alasan.text.trim().isEmpty) {
      setState(() => _galat = 'Alasan koreksi wajib diisi.');
      return;
    }
    setState(() {
      _sibuk = true;
      _galat = null;
    });
    try {
      final res = await kantinStokKoreksi(
        ref,
        key: widget.keySesi,
        idProduk: widget.baris.idProduk,
        arah: _arah,
        jumlah: n,
        alasan: _alasan.text.trim(),
      );
      if (mounted) Navigator.pop(context, res);
    } catch (e) {
      setState(() {
        _sibuk = false;
        _galat = kantinPesanError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.baris;
    return AlertDialog(
      title: const Text('Koreksi Stok'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(b.nama, style: context.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
            Text('Harga ${rp(b.harga)} · stok sistem ${b.stokSistem}', style: context.bodySmall),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'masuk', label: Text('Barang Masuk'), icon: Icon(Icons.add)),
                ButtonSegment(value: 'keluar', label: Text('Barang Keluar'), icon: Icon(Icons.remove)),
              ],
              selected: {_arah},
              onSelectionChanged: (s) => setState(() => _arah = s.first),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _jumlah,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Jumlah',
                helperText: 'Jumlah barang yang ditambahkan atau dikurangi.',
              ),
            ),
            TextField(
              controller: _alasan,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Alasan (wajib)',
                hintText: 'Contoh: barang titipan baru diterima dari penitip',
              ),
            ),
            if (_galat != null) KantinBanner(teks: _galat!, jenis: JenisBanner.merah),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _sibuk ? null : () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(onPressed: _sibuk ? null : _simpan, child: const Text('Catat')),
      ],
    );
  }
}

/// Riwayat perubahan stok satu produk (append-only).
class StokLogScreen extends HookConsumerWidget {
  const StokLogScreen({
    super.key,
    required this.keySesi,
    required this.idProduk,
    required this.namaProduk,
  });

  final String keySesi;
  final int idProduk;
  final String namaProduk;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(kantinStokLogProvider((key: keySesi, idProduk: idProduk)));
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Stok')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(kantinStokLogProvider((key: keySesi, idProduk: idProduk)).future),
        child: data.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => KantinPesan(ikon: Icons.lock_outline, teks: kantinPesanError(e)),
          data: (d) {
            if (d.log.isEmpty) {
              return KantinPesan(
                ikon: Icons.history,
                teks: 'Belum ada riwayat stok untuk $namaProduk.',
              );
            }
            return ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              itemCount: d.log.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                if (i == 0) {
                  return Card(
                    color: context.colorPrimary.withValues(alpha: 0.06),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            namaProduk,
                            style: context.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '${d.log.length} perubahan stok tercatat',
                            style: context.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return _KartuLog(log: d.log[i - 1]);
              },
            );
          },
        ),
      ),
    );
  }
}

/// Satu baris riwayat stok.
class _KartuLog extends StatelessWidget {
  const _KartuLog({required this.log});

  final KantinStokLog log;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    log.labelSumber,
                    style: context.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  log.jumlah > 0 ? '+${log.jumlah}' : '${log.jumlah}',
                  style: context.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: log.masuk ? Colors.green.shade700 : Colors.red,
                  ),
                ),
              ],
            ),
            Text('Stok ${log.stokSebelum} -> ${log.stokSesudah}', style: context.bodySmall),
            if (log.alasan.isNotEmpty) Text('Alasan: ${log.alasan}', style: context.bodySmall),
            if (log.catatan.isNotEmpty && log.catatan != log.alasan)
              Text('Catatan: ${log.catatan}', style: context.bodySmall),
            if (log.operator.isNotEmpty || log.createdAt.isNotEmpty)
              Text(
                [
                  if (log.operator.isNotEmpty) 'oleh ${log.operator}',
                  if (log.createdAt.isNotEmpty) log.createdAt,
                ].join(' · '),
                style: context.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}
