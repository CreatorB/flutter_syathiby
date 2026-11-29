import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:syathiby/models/kantin/kantin_models.dart';
import 'package:syathiby/models/kantin/kantin_titipan_models.dart';
import 'package:syathiby/models/kantin/kantin_titipan_repository.dart';
import 'package:syathiby/utils/extension/typography.dart';

import 'kantin_widgets.dart';

/// Form input barang manual untuk kasir: barang yang belum ada di katalog
/// kantin (mis. titipan yang baru diserahkan). Hasilnya [BarisKeranjang]
/// yang ditambahkan ke keranjang kasir.
class ProdukManuelSheet extends HookConsumerWidget {
  const ProdukManuelSheet({super.key, required this.keySesi});

  final String keySesi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nama = useTextEditingController();
    final harga = useTextEditingController();
    final jumlah = useTextEditingController();
    final setor = useTextEditingController();
    final jenis = useState('milik');
    final idPenitip = useState(0);
    final namaPenitip = useState('');
    final galat = useState<String?>(null);

    void simpan() {
      final n = nama.text.trim();
      if (n.isEmpty) {
        galat.value = 'Nama barang wajib diisi.';
        return;
      }
      if (n.length > 100) {
        galat.value = 'Nama barang maksimal 100 karakter.';
        return;
      }
      final h = angkaDari(harga.text);
      if (h <= 0) {
        galat.value = 'Harga jual harus lebih dari 0.';
        return;
      }
      final j = angkaDari(jumlah.text);
      if (j <= 0) {
        galat.value = 'Jumlah harus lebih dari 0.';
        return;
      }
      var idP = 0;
      var nP = '';
      var s = 0;
      if (jenis.value == 'titipan') {
        nP = namaPenitip.value.trim();
        if (nP.isEmpty) {
          galat.value = 'Nama penitip wajib diisi untuk barang titipan.';
          return;
        }
        idP = idPenitip.value;
        final sTeks = setor.text.trim();
        if (sTeks.isNotEmpty) {
          s = angkaDari(sTeks);
          if (s <= 0) {
            galat.value = 'Harga setor harus lebih dari 0.';
            return;
          }
          if (s > h) {
            galat.value = 'Harga setor ke penitip tidak boleh melebihi harga jual.';
            return;
          }
        }
      }
      Navigator.of(context).pop(
        BarisKeranjang.manual(
          nama: n,
          harga: h,
          jumlah: j,
          jenis: jenis.value,
          idPenitip: idP,
          namaPenitip: nP,
          hargaSetor: s,
        ),
      );
    }

    InputDecoration dekor(String label, {String? hint}) =>
        InputDecoration(labelText: label, hintText: hint, border: const OutlineInputBorder(), isDense: true);

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Input Barang Manual', style: context.bodyMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 4),
            Text(
              'Barang ini belum ada di katalog. Setelah transaksi disimpan, barangnya tersimpan sebagai katalog '
              'supaya bisa dicari lagi.',
              style: context.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nama,
              maxLength: 100,
              decoration: dekor('Nama barang', hint: 'contoh: Keripik Kentang'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: harga,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: dekor('Harga jual (Rp)'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: jumlah,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: dekor('Jumlah'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'milik', label: Text('Milik pondok')),
                ButtonSegment(value: 'titipan', label: Text('Titipan')),
              ],
              selected: {jenis.value},
              onSelectionChanged: (s) {
                jenis.value = s.first;
                galat.value = null;
              },
            ),
            if (jenis.value == 'titipan') ...[
              const SizedBox(height: 8),
              _FieldPenitip(
                onCari: (teks) async {
                  if (!context.mounted) return const <KantinPenitip>[];
                  return kantinCariPenitip(ref, keySesi, teks);
                },
                onPilih: (id, nP) {
                  idPenitip.value = id;
                  namaPenitip.value = nP;
                },
              ),
              const SizedBox(height: 8),
              TextField(
                controller: setor,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: dekor('Harga setor ke penitip per unit (Rp)', hint: 'tidak boleh melebihi harga jual'),
              ),
            ],
            if (galat.value != null) KantinBanner(teks: galat.value!, jenis: JenisBanner.merah),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: simpan,
              icon: const Icon(Icons.add_shopping_cart),
              label: const Text('Tambah ke Keranjang'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Saran penitip yang cocok dengan teks yang diketik kasir.
///
/// Teks kosong tidak menghasilkan saran (kasir yang mengetik nama baru tetap
/// boleh), pencocokan tidak membedakan huruf besar-kecil, dan Jumlah saran
/// dibatasi supaya daftar tidak menutupi form.
List<KantinPenitip> penitipSaran(
  List<KantinPenitip> semua,
  String teks, {
  int maks = 5,
}) {
  final q = teks.trim().toLowerCase();
  if (q.isEmpty) return const [];
  return semua.where((s) => s.nama.toLowerCase().contains(q)).take(maks).toList();
}

/// Kolom nama penitip: memberi saran penitip yang sudah ada, tapi nama baru
/// tetap boleh diketik bebas.
class _FieldPenitip extends StatefulWidget {
  const _FieldPenitip({required this.onCari, required this.onPilih});

  final Future<List<KantinPenitip>> Function(String teks) onCari;
  final void Function(int id, String nama) onPilih;

  @override
  State<_FieldPenitip> createState() => _FieldPenitipState();
}

class _FieldPenitipState extends State<_FieldPenitip> {
  final TextEditingController _ctrl = TextEditingController();
  List<KantinPenitip> _sarangan = const [];
  Timer? _timer;
  int _urut = 0;
  int _id = 0;
  String _namaDipilih = '';

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _ubah(String v) {
    if (_id != 0 && v.trim() != _namaDipilih) {
      _id = 0;
      _namaDipilih = '';
    }
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 250), () => _cari(v));
    widget.onPilih(_id, v.trim());
  }

  Future<void> _cari(String v) async {
    final urut = ++_urut;
    try {
      final hasil = await widget.onCari(v.trim());
      if (!mounted || urut != _urut) return;
      setState(() => _sarangan = hasil);
    } catch (_) {
      if (!mounted || urut != _urut) return;
      setState(() => _sarangan = const []);
    }
  }

  void _pilih(KantinPenitip o) {
    _id = o.id;
    _namaDipilih = o.nama;
    widget.onPilih(o.id, o.nama);
  }

  KantinPenitip? _cocok(String teks) {
    final q = teks.trim().toLowerCase();
    if (q.isEmpty) return null;
    for (final s in _sarangan) {
      if (s.nama.toLowerCase() == q) return s;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final saran = penitipSaran(_sarangan, _ctrl.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _ctrl,
          onChanged: _ubah,
          onSubmitted: (v) {
            final cocok = _cocok(v);
            if (cocok != null) {
              _pilih(cocok);
            } else {
              widget.onPilih(_id, v.trim());
            }
          },
          decoration: const InputDecoration(
            labelText: 'Nama penitip',
            hintText: 'Pilih penitip yang ada atau ketik nama baru',
            prefixIcon: Icon(Icons.people_outline),
            border: OutlineInputBorder(),
            isDense: true,
          ),
        ),
        if (saran.isNotEmpty) ...[
          const SizedBox(height: 4),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: Theme.of(context).dividerColor),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                for (final o in saran)
                  ListTile(
                    dense: true,
                    visualDensity: VisualDensity.compact,
                    leading: const Icon(Icons.person_outline, size: 20),
                    title: Text(o.nama),
                    subtitle: o.kontak.isEmpty ? null : Text(o.kontak),
                    onTap: () {
                      _ctrl.text = o.nama;
                      _pilih(o);
                      setState(() => _sarangan = const []);
                    },
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
