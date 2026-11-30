import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../konfigurasi/format_rupiah.dart';
import '../konfigurasi/tema_aplikasi.dart';
import '../layanan/layanan_inventaris.dart';
import '../model/produk_model.dart';

/// Menampilkan bottom sheet transaksi cepat Stok Masuk, Stok Keluar, atau Penyesuaian.
Future<bool?> tampilkanDialogMutasiStok({
  required BuildContext context,
  required ProdukModel produk,
  required String jenisTransaksiAwal,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: TemaAplikasi.permukaanKartu,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _KontenMutasiStok(
      produk: produk,
      jenisTransaksiAwal: jenisTransaksiAwal,
    ),
  );
}

class _KontenMutasiStok extends StatefulWidget {
  final ProdukModel produk;
  final String jenisTransaksiAwal;

  const _KontenMutasiStok({
    required this.produk,
    required this.jenisTransaksiAwal,
  });

  @override
  State<_KontenMutasiStok> createState() => _KontenMutasiStokState();
}

class _KontenMutasiStokState extends State<_KontenMutasiStok> {
  final _kunciForm = GlobalKey<FormState>();
  late String _jenisTransaksi;
  late TextEditingController _pengontrolJumlah;
  late TextEditingController _pengontrolCatatan;
  bool _sedangMenyimpan = false;
  String? _pesanGalat;

  @override
  void initState() {
    super.initState();
    _jenisTransaksi = widget.jenisTransaksiAwal;
    _pengontrolJumlah = TextEditingController(
      text: _jenisTransaksi == 'PENYESUAIAN'
          ? widget.produk.stokSaatIni.toString()
          : '1',
    );
    _pengontrolCatatan = TextEditingController();
  }

  @override
  void dispose() {
    _pengontrolJumlah.dispose();
    _pengontrolCatatan.dispose();
    super.dispose();
  }

  Future<void> _simpanTransaksi() async {
    if (!_kunciForm.currentState!.validate()) {
      return;
    }

    final jumlah = int.tryParse(_pengontrolJumlah.text.trim()) ?? 0;
    setState(() {
      _sedangMenyimpan = true;
      _pesanGalat = null;
    });

    try {
      final layanan = context.read<LayananInventaris>();
      await layanan.prosesMutasiStok(
        produkId: widget.produk.id!,
        jenisTransaksi: _jenisTransaksi,
        jumlah: jumlah,
        catatan: _pengontrolCatatan.text.trim().isEmpty
            ? _catatanBawaan()
            : _pengontrolCatatan.text.trim(),
      );

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (kesalahan) {
      setState(() {
        _pesanGalat = kesalahan.toString().replaceFirst('Exception: ', '');
        _sedangMenyimpan = false;
      });
    }
  }

  String _catatanBawaan() {
    switch (_jenisTransaksi) {
      case 'MASUK':
        return 'Penambahan stok masuk';
      case 'KELUAR':
        return 'Penjualan / stok keluar';
      default:
        return 'Penyesuaian stok fisik';
    }
  }

  @override
  Widget build(BuildContext context) {
    final jarakBawahKeyboard = MediaQuery.of(context).viewInsets.bottom;
    final jumlahPratinjau = int.tryParse(_pengontrolJumlah.text.trim()) ?? 0;
    final estimasiLaba = _jenisTransaksi == 'KELUAR'
        ? widget.produk.labaPerUnit * jumlahPratinjau
        : 0.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + jarakBawahKeyboard),
      child: Form(
        key: _kunciForm,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: TemaAplikasi.garisBatas,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Mutasi Stok: ${widget.produk.namaProduk}',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: TemaAplikasi.teksUtama,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Stok tersedia saat ini: ${widget.produk.stokSaatIni} ${widget.produk.satuan}',
              style: const TextStyle(
                fontSize: 13,
                color: TemaAplikasi.teksRedup,
              ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'KELUAR',
                  label: Text('Stok Keluar'),
                  icon: Icon(Icons.remove_circle_outline),
                ),
                ButtonSegment(
                  value: 'MASUK',
                  label: Text('Stok Masuk'),
                  icon: Icon(Icons.add_circle_outline),
                ),
                ButtonSegment(
                  value: 'PENYESUAIAN',
                  label: Text('Opname'),
                  icon: Icon(Icons.tune),
                ),
              ],
              selected: {_jenisTransaksi},
              onSelectionChanged: (pilihan) {
                setState(() {
                  _jenisTransaksi = pilihan.first;
                  _pesanGalat = null;
                  if (_jenisTransaksi == 'PENYESUAIAN') {
                    _pengontrolJumlah.text =
                        widget.produk.stokSaatIni.toString();
                  } else if (_pengontrolJumlah.text == '0') {
                    _pengontrolJumlah.text = '1';
                  }
                });
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _pengontrolJumlah,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: _jenisTransaksi == 'PENYESUAIAN'
                    ? 'Jumlah Stok Fisik Baru (${widget.produk.satuan})'
                    : 'Jumlah (${widget.produk.satuan})',
                prefixIcon: const Icon(Icons.numbers_outlined),
              ),
              validator: (nilai) {
                final angka = int.tryParse((nilai ?? '').trim());
                if (angka == null) {
                  return 'Masukkan angka bulat yang valid';
                }
                if (_jenisTransaksi != 'PENYESUAIAN' && angka <= 0) {
                  return 'Jumlah harus lebih dari 0';
                }
                if (_jenisTransaksi == 'PENYESUAIAN' && angka < 0) {
                  return 'Stok tidak boleh kurang dari 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _pengontrolCatatan,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                hintText: 'Contoh: Terjual ke pelanggan / Restock supplier',
                prefixIcon: Icon(Icons.notes_outlined),
              ),
            ),
            if (_jenisTransaksi == 'KELUAR' && jumlahPratinjau > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: TemaAplikasi.hijauLembut,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Estimasi Laba Transaksi',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: TemaAplikasi.primerHijau,
                      ),
                    ),
                    Text(
                      FormatRupiah.formatNominal(estimasiLaba),
                      style: TemaAplikasi.gayaAngka(
                        ukuran: 15,
                        tebal: FontWeight.w800,
                        warna: TemaAplikasi.primerHijau,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (_pesanGalat != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: TemaAplikasi.merahLembut,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _pesanGalat!,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: TemaAplikasi.bahayaMerah,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _sedangMenyimpan
                        ? null
                        : () => Navigator.of(context).pop(false),
                    child: const Text('Batal'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _sedangMenyimpan ? null : _simpanTransaksi,
                    child: _sedangMenyimpan
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Simpan Mutasi'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
