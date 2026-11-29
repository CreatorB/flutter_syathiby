import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:syathiby/di/providers.dart';
import 'package:syathiby/models/kantin/kantin_repository.dart';
import 'package:syathiby/models/kantin/kantin_topup_berkas_repository.dart';
import 'package:syathiby/models/kantin/kantin_topup_models.dart';
import 'package:syathiby/models/kantin/kantin_topup_repository.dart';
import 'package:syathiby/presentation/kantin/kantin_widgets.dart';
import 'package:syathiby/presentation/widgets/gambar_zoom.dart';
import 'package:syathiby/utils/extension/color.dart';
import 'package:syathiby/utils/extension/typography.dart';

/// Verifikasi top-up saldo oleh tim keuangan.
///
/// ACC top-up saldo adalah urusan tim keuangan -- kasir kantin menjaga
/// aktivitas keseharian di lapangan (tap kartu, input barang) dan tidak
/// boleh menyetujui pengeluaran uang. Server juga menolak kasir.
class TopupVerifikasiScreen extends ConsumerStatefulWidget {
  const TopupVerifikasiScreen({super.key});

  @override
  ConsumerState<TopupVerifikasiScreen> createState() =>
      _TopupVerifikasiScreenState();
}

class _TopupVerifikasiScreenState extends ConsumerState<TopupVerifikasiScreen> {
  String _status = 'menunggu';
  bool _sibuk = false;
  bool _sibukBerkas = false;
  final Map<int, String> _terpilih = <int, String>{};

  static const _statusList = <String, String>{
    'menunggu': 'Menunggu',
    'disetujui': 'Disetujui',
    'ditolak': 'Ditolak',
  };

  Future<void> _setujui(String key, TopupSaldo t) async {
    final catatan = await showDialog<String>(
      context: context,
      builder: (ctx) => _DialogCatatanAdmin(
        judul: 'Setujui ${t.kode}',
        catatanAwal: '',
        aksiSimpan: 'Setujui',
      ),
    );
    if (catatan == null) return;
    final ok = await _jalan(
      () => kantinTopupSetuju(
        ref,
        key: key,
        id: t.id,
        catatanAdmin: catatan,
      ),
    );
    if (ok) _notif('Pengajuan ${t.kode} disetujui.');
  }

  Future<void> _tolak(String key, TopupSaldo t) async {
    final hasil = await showDialog<_HasilTolak>(
      context: context,
      builder: (ctx) => _DialogTolak(judul: 'Tolak ${t.kode}'),
    );
    if (hasil == null) return;
    final ok = await _jalan(
      () => kantinTopupTolak(
        ref,
        key: key,
        id: t.id,
        alasan: hasil.alasan,
        catatanAdmin: hasil.catatan,
      ),
    );
    if (ok) _notif('Pengajuan ${t.kode} ditolak.');
  }

  Future<void> _ubahCatatan(String key, TopupSaldo t) async {
    final catatan = await showDialog<String>(
      context: context,
      builder: (ctx) => _DialogCatatanAdmin(
        judul: 'Ubah Catatan ${t.kode}',
        catatanAwal: t.catatanAdmin,
        aksiSimpan: 'Simpan',
        hint: 'Kosongkan bila catatan ingin dihapus',
      ),
    );
    if (catatan == null) return;
    final ok = await _jalan(
      () => kantinTopupCatatan(
        ref,
        key: key,
        id: t.id,
        catatanAdmin: catatan,
      ),
    );
    if (ok) _notif('Catatan admin untuk ${t.kode} disimpan.');
  }

  Future<void> _bulkSetuju(String key) async {
    if (_terpilih.isEmpty) return;
    final catatan = await showDialog<String>(
      context: context,
      builder: (ctx) => _DialogCatatanAdmin(
        judul: 'Setujui ${_terpilih.length} pengajuan',
        catatanAwal: '',
        aksiSimpan: 'Setujui',
      ),
    );
    if (catatan == null) return;
    final ids = _terpilih.keys.toList();
    await _jalan(() async {
      final hasil = await kantinTopupBulkSetuju(
        ref,
        key: key,
        ids: ids,
        catatanAdmin: catatan,
      );
      await _tampilkanHasilBulk(hasil);
    });
  }

  Future<void> _bulkTolak(String key) async {
    if (_terpilih.isEmpty) return;
    final hasil = await showDialog<_HasilTolak>(
      context: context,
      builder: (ctx) => _DialogTolak(
        judul: 'Tolak ${_terpilih.length} pengajuan',
      ),
    );
    if (hasil == null) return;
    final ids = _terpilih.keys.toList();
    await _jalan(() async {
      final hasilBulk = await kantinTopupBulkTolak(
        ref,
        key: key,
        ids: ids,
        alasan: hasil.alasan,
        catatanAdmin: hasil.catatan,
      );
      await _tampilkanHasilBulk(hasilBulk);
    });
  }

  /// Jalankan aksi server lalu segarkan daftar.
  Future<bool> _jalan(Future<void> Function() aksi) async {
    if (_sibuk) return false;
    setState(() => _sibuk = true);
    try {
      await aksi();
      ref.invalidate(kantinTopupProvider);
      return true;
    } catch (e) {
      _notif(kantinPesanError(e));
      return false;
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  void _notif(String pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(pesan)));
  }

  Future<void> _tampilkanHasilBulk(TopupBulkHasil hasil) async {
    final petaKode = Map<int, String>.from(_terpilih);
    final gagal = hasil.barisGagal;
    if (mounted) setState(() => _terpilih.clear());
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Hasil pemrosesan ${hasil.berhasil + hasil.gagal} pengajuan',
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BarisNilai('Berhasil', '${hasil.berhasil} pengajuan'),
              BarisNilai('Gagal', '${hasil.gagal} pengajuan'),
              if (gagal.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Pengajuan yang gagal:', style: ctx.bodyMediumBold),
                const SizedBox(height: 4),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final b in gagal)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '- ${petaKode[b.id] ?? b.id}: ${b.pesan}',
                              style: ctx.bodySmall,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _tampilkanHasilImpor(TopupImporHasil hasil) async {
    final gagal = hasil.barisGagal;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import selesai'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BarisNilai('Diproses', '${hasil.berhasil} pengajuan'),
              BarisNilai('Gagal', '${hasil.gagal} pengajuan'),
              BarisNilai('Dilewati', '${hasil.lewati} pengajuan'),
              if (gagal.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Baris yang gagal:', style: ctx.bodyMediumBold),
                const SizedBox(height: 4),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final b in gagal)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '- ${b.kode}: ${b.pesan}',
                              style: ctx.bodySmall,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _ekspor(String key, String format) async {
    if (_sibukBerkas) return;
    setState(() => _sibukBerkas = true);
    try {
      final bytes = await kantinTopupUnduhRiwayat(
        key: key,
        format: format,
        status: _status,
      );
      final nama = 'riwayat-topup-$_status-${_capak()}';
      final lokasi = await _simpanBerkas(nama: nama, ext: format, bytes: bytes);
      _notif(_pesanSimpan(lokasi, 'Berkas riwayat top-up ($format)'));
    } on TopupBerkasException catch (e) {
      _notif(e.message);
    } catch (e) {
      _notif(kantinPesanError(e));
    } finally {
      if (mounted) setState(() => _sibukBerkas = false);
    }
  }

  Future<void> _unduhTemplate(String key) async {
    if (_sibukBerkas) return;
    setState(() => _sibukBerkas = true);
    try {
      final bytes = await kantinTopupUnduhTemplate(key: key);
      final nama = 'template-acc-topup-${_capak()}';
      final lokasi = await _simpanBerkas(nama: nama, ext: 'xlsx', bytes: bytes);
      _notif(_pesanSimpan(lokasi, 'Template ACC top-up'));
    } on TopupBerkasException catch (e) {
      _notif(e.message);
    } catch (e) {
      _notif(kantinPesanError(e));
    } finally {
      if (mounted) setState(() => _sibukBerkas = false);
    }
  }

  Future<void> _importBerkas(String key) async {
    if (_sibukBerkas) return;
    FilePickerResult? pilihan;
    try {
      pilihan = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'csv'],
        withData: true,
      );
    } catch (e) {
      _notif('Pemilih berkas tidak bisa dibuka di perangkat ini.');
      return;
    }
    if (pilihan == null || pilihan.files.isEmpty) return;
    final berkas = pilihan.files.first;
    final ekstensi = berkas.name.contains('.')
        ? berkas.name.split('.').last.toLowerCase()
        : '';
    if (ekstensi != 'xlsx' && ekstensi != 'csv') {
      _notif('Format berkas harus .xlsx atau .csv.');
      return;
    }
    if (berkas.size > topupBerkasMaksBytes) {
      _notif('Ukuran berkas maksimal 5 MB.');
      return;
    }
    final bytes = await _bacaBytes(berkas);
    if (bytes == null || bytes.isEmpty) {
      _notif('Berkas tidak bisa dibaca. Coba pilih berkas lain.');
      return;
    }
    setState(() => _sibukBerkas = true);
    try {
      final hasil = await kantinTopupImpor(
        key: key,
        bytes: bytes,
        namaBerkas: berkas.name,
      );
      ref.invalidate(kantinTopupProvider);
      if (mounted) await _tampilkanHasilImpor(hasil);
    } on TopupBerkasException catch (e) {
      _notif(e.message);
    } catch (e) {
      _notif(kantinPesanError(e));
    } finally {
      if (mounted) setState(() => _sibukBerkas = false);
    }
  }

  Future<Uint8List?> _bacaBytes(PlatformFile berkas) async {
    if (berkas.bytes != null) return berkas.bytes;
    final path = berkas.path;
    if (!kIsWeb && path != null && path.isNotEmpty) {
      try {
        return await File(path).readAsBytes();
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  Future<String> _simpanBerkas({
    required String nama,
    required String ext,
    required Uint8List bytes,
  }) async {
    return FileSaver.instance.saveFile(
      name: nama,
      bytes: bytes,
      ext: ext,
      mimeType: ext == 'csv' ? MimeType.csv : MimeType.microsoftExcel,
    );
  }

  String _pesanSimpan(String lokasi, String apa) {
    final p = lokasi.trim();
    if (p.isNotEmpty && (p.contains('/') || p.contains('\\'))) {
      return '$apa tersimpan di $p';
    }
    return '$apa berhasil diunduh.';
  }

  String _capak() {
    final n = DateTime.now();
    final bulan = n.month.toString().padLeft(2, '0');
    final hari = n.day.toString().padLeft(2, '0');
    final jam = n.hour.toString().padLeft(2, '0');
    final menit = n.minute.toString().padLeft(2, '0');
    return '${n.year}$bulan$hari-$jam$menit';
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(getCurrentUserProvider);
    final key = '${currentUser?.key}';
    final daftar = ref.watch(kantinTopupProvider((key: key, status: _status)));

    return Scaffold(
      appBar: AppBar(title: const Text('Verifikasi Top-up Saldo')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final s in _statusList.entries)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(_statusList[s.key]!),
                        selected: _status == s.key,
                        onSelected: (_) => setState(() {
                          _status = s.key;
                          _terpilih.clear();
                        }),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  OutlinedButton.icon(
                    onPressed: _sibukBerkas || _sibuk ? null : () => _ekspor(key, 'xlsx'),
                    icon: const Icon(Icons.download_outlined, size: 18),
                    label: const Text('Ekspor .xlsx'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _sibukBerkas || _sibuk ? null : () => _ekspor(key, 'csv'),
                    icon: const Icon(Icons.download_outlined, size: 18),
                    label: const Text('Ekspor .csv'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _sibukBerkas || _sibuk ? null : () => _unduhTemplate(key),
                    icon: const Icon(Icons.table_view_outlined, size: 18),
                    label: const Text('Unduh Template'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _sibukBerkas || _sibuk ? null : () => _importBerkas(key),
                    icon: const Icon(Icons.upload_file, size: 18),
                    label: const Text('Import Excel'),
                  ),
                ],
              ),
            ),
          ),
          if (_terpilih.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
              child: _PanelTerpilih(
                jumlah: _terpilih.length,
                sibuk: _sibuk || _sibukBerkas,
                onSetuju: () => _bulkSetuju(key),
                onTolak: () => _bulkTolak(key),
                onBersihkan: () => setState(() => _terpilih.clear()),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(kantinTopupProvider);
                await ref.read(kantinTopupProvider((key: key, status: _status)).future);
              },
              child: daftar.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => ListView(
                  children: [
                    const SizedBox(height: 120),
                    KantinPesan(
                      ikon: Icons.lock_outline,
                      teks: kantinPesanError(e),
                    ),
                  ],
                ),
                data: (d) {
                  if (d.items.isEmpty) {
                    return ListView(
                      children: [
                        const SizedBox(height: 120),
                        KantinPesan(
                          ikon: Icons.receipt_long_outlined,
                          teks: _status == 'menunggu'
                              ? 'Tidak ada pengajuan top-up yang menunggu.'
                              : 'Tidak ada pengajuan pada status ini.',
                        ),
                      ],
                    );
                  }
                  return ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                    itemCount: d.items.length,
                    itemBuilder: (context, i) {
                      final t = d.items[i];
                      return _KartuTopup(
                        topup: t,
                        keySesi: key,
                        sibuk: _sibuk,
                        terpilih: _terpilih.containsKey(t.id),
                        onUbahTerpilih: _status == 'menunggu'
                            ? (v) => setState(() {
                                  if (v) {
                                    _terpilih[t.id] = t.kode;
                                  } else {
                                    _terpilih.remove(t.id);
                                  }
                                })
                            : null,
                        onSetuju: () => _setujui(key, t),
                        onTolak: () => _tolak(key, t),
                        onUbahCatatan: () => _ubahCatatan(key, t),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Panel aksi untuk pengajuan yang sedang dipilih.
class _PanelTerpilih extends StatelessWidget {
  const _PanelTerpilih({
    required this.jumlah,
    required this.sibuk,
    required this.onSetuju,
    required this.onTolak,
    required this.onBersihkan,
  });

  final int jumlah;
  final bool sibuk;
  final VoidCallback onSetuju;
  final VoidCallback onTolak;
  final VoidCallback onBersihkan;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: context.colorPrimaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$jumlah pengajuan dipilih',
                  style: context.bodyMediumBold?.copyWith(
                    color: context.colorOnPrimaryContainer,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Batalkan pilihan',
                onPressed: sibuk ? null : onBersihkan,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: sibuk ? null : onSetuju,
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: Text('Setuju Terpilih ($jumlah)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: sibuk ? null : onTolak,
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: Text('Tolak Terpilih ($jumlah)'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Satu kartu pengajuan top-up.
class _KartuTopup extends StatefulWidget {
  const _KartuTopup({
    required this.topup,
    required this.keySesi,
    required this.sibuk,
    required this.onSetuju,
    required this.onTolak,
    required this.onUbahCatatan,
    this.terpilih = false,
    this.onUbahTerpilih,
  });

  final TopupSaldo topup;
  final String keySesi;
  final bool sibuk;
  final VoidCallback onSetuju;
  final VoidCallback onTolak;
  final VoidCallback onUbahCatatan;
  final bool terpilih;
  final ValueChanged<bool>? onUbahTerpilih;

  @override
  State<_KartuTopup> createState() => _KartuTopupState();
}

class _KartuTopupState extends State<_KartuTopup> {
  bool _bukaBukti = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.topup;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (widget.onUbahTerpilih != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Checkbox(
                      value: widget.terpilih,
                      onChanged: widget.sibuk
                          ? null
                          : (v) => widget.onUbahTerpilih!(v ?? false),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                Expanded(
                  child: Text(t.kode, style: context.bodyMediumBold),
                ),
                Text(
                  rp(t.nominal),
                  style: context.titleMediumBold?.copyWith(
                    color: context.colorPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('${t.namaSantri}  (NIS ${t.nis})', style: context.bodyMedium),
            Text('Wali: ${t.namaWali} (${t.noWali})', style: context.bodySmall),
            const SizedBox(height: 6),
            _Baris(label: 'Pengirim', nilai: t.namaPengirim),
            _Baris(
              label: 'Rekening tujuan',
              nilai: t.bankRekening.isEmpty
                  ? '-'
                  : '${t.bankRekening} ${t.noRekening}',
            ),
            if (t.tanggalTransfer.isNotEmpty)
              _Baris(label: 'Tanggal TF', nilai: t.tanggalTransfer),
            if (t.catatan.isNotEmpty) _Baris(label: 'Catatan', nilai: t.catatan),
            _Baris(label: 'Diajukan', nilai: t.diajukanPada),
            if (t.diprosesOleh.isNotEmpty) ...[
              _Baris(label: 'Diproses', nilai: '${t.diprosesOleh} ${t.diprosesPada}'),
              if (t.alasanTolak.isNotEmpty)
                _Baris(label: 'Alasan', nilai: t.alasanTolak),
            ],
            if (t.adaCatatanAdmin) ...[
              _Baris(label: 'Catatan Admin', nilai: t.catatanAdmin),
              if (t.catatanAdminOleh.isNotEmpty ||
                  t.catatanAdminPada.isNotEmpty)
                _Baris(
                  label: 'Ditulis',
                  nilai: [
                    if (t.catatanAdminOleh.isNotEmpty) t.catatanAdminOleh,
                    if (t.catatanAdminPada.isNotEmpty) t.catatanAdminPada,
                  ].join('  '),
                ),
            ],
            const SizedBox(height: 8),
            if (t.adaBukti)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _bukaBukti = !_bukaBukti),
                  icon: Icon(
                    _bukaBukti ? Icons.expand_less : Icons.receipt_long_outlined,
                    size: 18,
                  ),
                  label: Text(_bukaBukti ? 'Sembunyikan bukti' : 'Lihat bukti transfer'),
                ),
              )
            else
              Text('Bukti transfer tidak diunggah.', style: context.bodySmall),
            if (_bukaBukti && t.adaBukti) ...[
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () => showGambarZoom(
                  context,
                  url: kantinTopupBuktiUrl(widget.keySesi, t.id),
                  judul: 'Bukti ${t.kode}',
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    kantinTopupBuktiUrl(widget.keySesi, t.id),
                    fit: BoxFit.contain,
                    loadingBuilder: (ctx, child, progres) => progres == null
                        ? child
                        : const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                    errorBuilder: (ctx, e, _) => Text(
                      'Bukti tidak bisa dimuat.',
                      style: context.bodySmall?.copyWith(color: context.colorError),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Ketuk gambar untuk melihat penuh dan memperbesar.',
                style: context.bodySmall?.copyWith(color: context.colorOutline),
              ),
            ],
            if (t.menunggu) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: widget.sibuk ? null : widget.onSetuju,
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('Setujui'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.sibuk ? null : widget.onTolak,
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Tolak'),
                    ),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: widget.sibuk ? null : widget.onUbahCatatan,
                  icon: const Icon(Icons.edit_note_outlined, size: 18),
                  label: const Text('Ubah Catatan'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({required this.label, required this.nilai});

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: context.bodySmall?.copyWith(color: context.colorOutline),
            ),
          ),
          Expanded(child: Text(nilai, style: context.bodySmall)),
        ],
      ),
    );
  }
}

/// Dialog catatan admin (opsional) untuk persetujuan atau perubahan catatan.
class _DialogCatatanAdmin extends StatefulWidget {
  const _DialogCatatanAdmin({
    required this.judul,
    required this.catatanAwal,
    required this.aksiSimpan,
    this.hint = 'Contoh: Sudah dicek mutasi rekening',
  });

  final String judul;
  final String catatanAwal;
  final String aksiSimpan;
  final String hint;

  @override
  State<_DialogCatatanAdmin> createState() => _DialogCatatanAdminState();
}

class _DialogCatatanAdminState extends State<_DialogCatatanAdmin> {
  late final TextEditingController _teks =
      TextEditingController(text: widget.catatanAwal);

  @override
  void dispose() {
    _teks.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.judul),
      content: TextField(
        controller: _teks,
        maxLines: 3,
        maxLength: 300,
        autofocus: true,
        decoration: InputDecoration(
          labelText: 'Catatan Admin (opsional)',
          hintText: widget.hint,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_teks.text.trim()),
          child: Text(widget.aksiSimpan),
        ),
      ],
    );
  }
}

/// Hasil dialog penolakan: alasan wajib, catatan admin opsional.
class _HasilTolak {
  const _HasilTolak({required this.alasan, required this.catatan});

  final String alasan;
  final String catatan;
}

/// Dialog penolakan: alasan penolakan wajib, catatan admin opsional.
class _DialogTolak extends StatefulWidget {
  const _DialogTolak({required this.judul});

  final String judul;

  @override
  State<_DialogTolak> createState() => _DialogTolakState();
}

class _DialogTolakState extends State<_DialogTolak> {
  final _alasan = TextEditingController();
  final _catatan = TextEditingController();
  String? _galat;

  @override
  void dispose() {
    _alasan.dispose();
    _catatan.dispose();
    super.dispose();
  }

  void _kirim() {
    final alasan = _alasan.text.trim();
    if (alasan.isEmpty) {
      setState(() => _galat = 'Alasan penolakan wajib diisi.');
      return;
    }
    Navigator.of(context).pop(
      _HasilTolak(alasan: alasan, catatan: _catatan.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.judul),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _alasan,
              maxLines: 2,
              maxLength: 300,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Alasan penolakan',
                hintText: 'Contoh: nominal tidak sesuai bukti transfer',
                errorText: _galat,
              ),
              onChanged: (_) {
                if (_galat != null) setState(() => _galat = null);
              },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _catatan,
              maxLines: 2,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'Catatan Admin (opsional)',
                hintText: 'Contoh: Sudah dicek mutasi rekening',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _kirim,
          child: const Text('Tolak'),
        ),
      ],
    );
  }
}
