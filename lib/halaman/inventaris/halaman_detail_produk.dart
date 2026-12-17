import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../konfigurasi/format_rupiah.dart';
import '../../konfigurasi/tema_aplikasi.dart';
import '../../konfigurasi/transisi_halaman.dart';
import '../../layanan/layanan_ekspor_csv.dart';
import '../../layanan/layanan_inventaris.dart';
import '../../model/komponen_hpp_model.dart';
import '../../model/produk_model.dart';
import '../../model/riwayat_stok_model.dart';
import '../../widget/dialog_mutasi_stok.dart';
import '../../widget/lencana_status_stok.dart';
import 'halaman_form_produk.dart';

/// Halaman detail lengkap produk, rincian HPP, QR SKU internal, mutasi cepat, dan riwayat stok.
class HalamanDetailProduk extends StatefulWidget {
  final int produkId;

  const HalamanDetailProduk({
    super.key,
    required this.produkId,
  });

  @override
  State<HalamanDetailProduk> createState() => _HalamanDetailProdukState();
}

class _HalamanDetailProdukState extends State<HalamanDetailProduk> {
  List<KomponenHppModel> _daftarKomponenHpp = [];
  List<RiwayatStokModel> _riwayatProduk = [];
  bool _sedangMemuatRincian = true;

  @override
  void initState() {
    super.initState();
    _muatRincianTambahan();
  }

  Future<void> _muatRincianTambahan() async {
    setState(() => _sedangMemuatRincian = true);
    final layanan = context.read<LayananInventaris>();
    final komponen = await layanan.ambilKomponenHpp(widget.produkId);
    final riwayat = await layanan.ambilRiwayatProduk(widget.produkId);

    if (mounted) {
      setState(() {
        _daftarKomponenHpp = komponen;
        _riwayatProduk = riwayat;
        _sedangMemuatRincian = false;
      });
    }
  }

  void _tampilkanDialogQr(ProdukModel produk) {
    final kunciQrDialog = GlobalKey();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('QR Code SKU Produk'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RepaintBoundary(
              key: kunciQrDialog,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: TemaAplikasi.garisBatas),
                ),
                child: QrImageView(
                  data: produk.kodeSku,
                  version: QrVersions.auto,
                  size: 200,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              produk.namaProduk,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              produk.kodeSku,
              style: TemaAplikasi.gayaAngka(
                ukuran: 14,
                warna: TemaAplikasi.navyMerek,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tempelkan stiker QR ini pada kemasan atau rak barang untuk scan cepat terima stok masuk dan catat stok keluar secara offline.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: TemaAplikasi.teksRedup),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
          FilledButton.icon(
            onPressed: () async {
              try {
                await LayananEksporCsv.bagikanGambarWidgetQr(
                  kunciWidgetQr: kunciQrDialog,
                  kodeSku: produk.kodeSku,
                  namaProduk: produk.namaProduk,
                );
              } catch (kesalahan) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Gagal membagikan QR: $kesalahan')),
                  );
                }
              }
            },
            icon: const Icon(Icons.share_outlined, size: 18),
            label: const Text('Bagikan QR'),
          ),
        ],
      ),
    );
  }

  Future<void> _konfirmasiHapusProduk(ProdukModel produk) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Produk?'),
        content: Text(
          'Produk "${produk.namaProduk}" beserta seluruh riwayat stoknya akan dihapus permanen dari penyimpanan lokal.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: TemaAplikasi.bahayaMerah,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (setuju == true && mounted) {
      await context.read<LayananInventaris>().hapusProduk(produk.id!);
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final layanan = context.watch<LayananInventaris>();
    final hasilCari =
        layanan.daftarProduk.where((p) => p.id == widget.produkId).toList();

    if (hasilCari.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Produk')),
        body: const Center(child: Text('Produk tidak ditemukan.')),
      );
    }

    final produk = hasilCari.first;
    final adaFoto = produk.pathFoto != null &&
        produk.pathFoto!.isNotEmpty &&
        File(produk.pathFoto!).existsSync();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Produk'),
        actions: [
          IconButton(
            onPressed: () => _tampilkanDialogQr(produk),
            tooltip: 'Tampilkan QR SKU',
            icon: const Icon(Icons.qr_code_2),
          ),
          IconButton(
            onPressed: () async {
              final diperbarui = await Navigator.of(context).push<bool>(
                buatRuteTransisiHalus(HalamanFormProduk(produkEdit: produk)),
              );
              if (diperbarui == true) {
                _muatRincianTambahan();
              }
            },
            tooltip: 'Edit Produk',
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            onPressed: () => _konfirmasiHapusProduk(produk),
            tooltip: 'Hapus Produk',
            icon: const Icon(
              Icons.delete_outline,
              color: TemaAplikasi.bahayaMerah,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _muatRincianTambahan,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // Foto & identitas utama produk
            Container(
              decoration: BoxDecoration(
                color: TemaAplikasi.permukaanKartu,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: TemaAplikasi.garisBatas),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (adaFoto)
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(16),
                      ),
                      child: Image.file(
                        File(produk.pathFoto!),
                        height: 200,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: TemaAplikasi.permukaanSekunder,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${produk.kodeSku} • ${produk.namaKategori ?? 'Umum'}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: TemaAplikasi.teksSekunder,
                                ),
                              ),
                            ),
                            LencanaStatusStok(produk: produk),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          produk.namaProduk,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: TemaAplikasi.teksUtama,
                            letterSpacing: -0.3,
                          ),
                        ),
                        if (produk.deskripsi.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            produk.deskripsi,
                            style: const TextStyle(
                              fontSize: 14,
                              color: TemaAplikasi.teksSekunder,
                              height: 1.4,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        const Divider(),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _kolomMetrik(
                                'Stok Tersedia',
                                '${produk.stokSaatIni} ${produk.satuan}',
                              ),
                            ),
                            Expanded(
                              child: _kolomMetrik(
                                'Batas Minimum',
                                '${produk.stokMinimum} ${produk.satuan}',
                              ),
                            ),
                            Expanded(
                              child: _kolomMetrik(
                                'Nilai Aset Stok',
                                FormatRupiah.formatNominal(
                                  produk.totalNilaiAsetStok,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Tombol aksi cepat mutasi stok (1 FilledButton + 1 OutlinedButton)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final berhasil = await tampilkanDialogMutasiStok(
                        context: context,
                        produk: produk,
                        jenisTransaksiAwal: 'MASUK',
                      );
                      if (berhasil == true) {
                        _muatRincianTambahan();
                      }
                    },
                    icon: const Icon(Icons.add_circle_outline),
                    label: const Text('Stok Masuk'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () async {
                      final berhasil = await tampilkanDialogMutasiStok(
                        context: context,
                        produk: produk,
                        jenisTransaksiAwal: 'KELUAR',
                      );
                      if (berhasil == true) {
                        _muatRincianTambahan();
                      }
                    },
                    icon: const Icon(Icons.shopping_bag_outlined),
                    label: const Text('Stok Keluar'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Rincian HPP & Margin Laba
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: TemaAplikasi.permukaanKartu,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: TemaAplikasi.garisBatas),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Struktur HPP & Keuntungan',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: TemaAplikasi.teksUtama,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _barisRincian(
                    'Harga Beli / Modal Awal',
                    FormatRupiah.formatNominal(produk.hargaBeliAwal),
                  ),
                  if (_daftarKomponenHpp.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    for (final komponen in _daftarKomponenHpp)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: _barisRincian(
                          '+ ${komponen.namaBiaya}',
                          FormatRupiah.formatNominal(komponen.nominal),
                          warnaTeks: TemaAplikasi.teksRedup,
                        ),
                      ),
                  ],
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider(),
                  ),
                  _barisRincian(
                    'Total HPP per ${produk.satuan}',
                    FormatRupiah.formatNominal(produk.hargaHpp),
                    tebal: true,
                  ),
                  const SizedBox(height: 6),
                  _barisRincian(
                    'Harga Jual',
                    FormatRupiah.formatNominal(produk.hargaJual),
                    tebal: true,
                    warnaNilai: TemaAplikasi.primerHijau,
                  ),
                  const SizedBox(height: 6),
                  _barisRincian(
                    'Laba Bersih / Unit (Margin ${FormatRupiah.formatPersen(produk.persenMargin)})',
                    FormatRupiah.formatNominal(produk.labaPerUnit),
                    tebal: true,
                    warnaNilai: produk.labaPerUnit >= 0
                        ? TemaAplikasi.primerHijau
                        : TemaAplikasi.bahayaMerah,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Riwayat mutasi stok khusus produk ini
            const Text(
              'Riwayat Mutasi Produk',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: TemaAplikasi.teksUtama,
              ),
            ),
            const SizedBox(height: 10),
            if (_sedangMemuatRincian)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_riwayatProduk.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: TemaAplikasi.permukaanKartu,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: TemaAplikasi.garisBatas),
                ),
                child: const Text(
                  'Belum ada catatan stok masuk atau keluar untuk produk ini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: TemaAplikasi.teksRedup),
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: TemaAplikasi.permukaanKartu,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: TemaAplikasi.garisBatas),
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < _riwayatProduk.length; i++) ...[
                      if (i > 0) const Divider(),
                      _itemRiwayat(_riwayatProduk[i], produk.satuan),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _kolomMetrik(String label, String nilai) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: TemaAplikasi.teksRedup),
        ),
        const SizedBox(height: 2),
        Text(
          nilai,
          style: TemaAplikasi.gayaAngka(
            ukuran: 14,
            tebal: FontWeight.w700,
            warna: TemaAplikasi.teksUtama,
          ),
        ),
      ],
    );
  }

  Widget _barisRincian(
    String label,
    String nilai, {
    bool tebal = false,
    Color? warnaTeks,
    Color? warnaNilai,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: tebal ? FontWeight.w700 : FontWeight.w400,
              color: warnaTeks ?? TemaAplikasi.teksSekunder,
            ),
          ),
        ),
        Text(
          nilai,
          style: TemaAplikasi.gayaAngka(
            ukuran: 14,
            tebal: tebal ? FontWeight.w800 : FontWeight.w600,
            warna: warnaNilai ?? TemaAplikasi.teksUtama,
          ),
        ),
      ],
    );
  }

  Widget _itemRiwayat(RiwayatStokModel item, String satuan) {
    final apakahKeluar = item.jenisTransaksi == 'KELUAR';
    final apakahMasuk = item.jenisTransaksi == 'MASUK';

    final Color warnaBadge;
    final String awalan;
    if (apakahMasuk) {
      warnaBadge = TemaAplikasi.primerHijau;
      awalan = '+';
    } else if (apakahKeluar) {
      warnaBadge = TemaAplikasi.aksenTerakota;
      awalan = '-';
    } else {
      warnaBadge = TemaAplikasi.teksSekunder;
      awalan = '±';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.jenisTransaksi,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: warnaBadge,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.catatan.isNotEmpty ? item.catatan : '-',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: TemaAplikasi.teksUtama,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  FormatRupiah.formatTanggalIndonesia(item.tanggalTransaksi),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: TemaAplikasi.teksRedup,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$awalan${item.jumlah} $satuan',
                style: TemaAplikasi.gayaAngka(
                  ukuran: 14.5,
                  tebal: FontWeight.w800,
                  warna: warnaBadge,
                ),
              ),
              if (apakahKeluar && item.estimasiLaba != 0)
                Text(
                  'Laba ${FormatRupiah.formatNominal(item.estimasiLaba)}',
                  style: TemaAplikasi.gayaAngka(
                    ukuran: 11.5,
                    tebal: FontWeight.w600,
                    warna: TemaAplikasi.primerHijau,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
