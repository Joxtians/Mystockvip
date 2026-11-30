import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../konfigurasi/format_rupiah.dart';
import '../../konfigurasi/tema_aplikasi.dart';
import '../../layanan/layanan_ekspor_csv.dart';
import '../../layanan/layanan_inventaris.dart';
import '../../model/produk_model.dart';
import '../../widget/efek_tekan_halus.dart';
import '../../widget/lencana_status_stok.dart';

/// Halaman Katalog Produk khusus pelanggan (menyembunyikan harga modal & HPP).
class HalamanKatalog extends StatefulWidget {
  const HalamanKatalog({super.key});

  @override
  State<HalamanKatalog> createState() => _HalamanKatalogState();
}

class _HalamanKatalogState extends State<HalamanKatalog> {
  final TextEditingController _pengontrolCari = TextEditingController();
  int? _kategoriDipilihId;

  @override
  void dispose() {
    _pengontrolCari.dispose();
    super.dispose();
  }

  void _tampilkanDetailPelanggan(ProdukModel produk, IconData ikonKategori) {
    final adaFoto = produk.pathFoto != null &&
        produk.pathFoto!.isNotEmpty &&
        File(produk.pathFoto!).existsSync();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: TemaAplikasi.permukaanKartu,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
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
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 190,
                color: TemaAplikasi.permukaanSekunder,
                child: adaFoto
                    ? Image.file(File(produk.pathFoto!), fit: BoxFit.cover)
                    : Icon(
                        ikonKategori,
                        size: 54,
                        color: TemaAplikasi.primerHijau,
                      ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  produk.namaKategori ?? 'Produk Pilihan',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: TemaAplikasi.teksRedup,
                  ),
                ),
                LencanaStatusStok(produk: produk, tampilkanJumlah: false),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              produk.namaProduk,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: TemaAplikasi.teksUtama,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${FormatRupiah.formatNominal(produk.hargaJual)} / ${produk.satuan}',
              style: TemaAplikasi.gayaAngka(
                ukuran: 18,
                tebal: FontWeight.w800,
                warna: TemaAplikasi.primerHijau,
              ),
            ),
            if (produk.deskripsi.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                produk.deskripsi,
                style: const TextStyle(
                  fontSize: 14,
                  color: TemaAplikasi.teksSekunder,
                  height: 1.45,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Kode SKU: ${produk.kodeSku}',
              style: const TextStyle(
                fontSize: 12,
                color: TemaAplikasi.teksRedup,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                LayananEksporCsv.bagikanInfoProdukKatalog(produk);
              },
              icon: const Icon(Icons.share_outlined),
              label: const Text('Bagikan Info Produk ke Pelanggan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final layanan = context.watch<LayananInventaris>();
    final daftarKategori = layanan.daftarKategori;
    final petaIkon = {
      for (final kategori in daftarKategori) kategori.id: kategori.ikonData,
    };

    final kataKunci = _pengontrolCari.text.trim().toLowerCase();
    final daftarTampil = layanan.produkKatalog.where((produk) {
      if (_kategoriDipilihId != null &&
          produk.kategoriId != _kategoriDipilihId) {
        return false;
      }
      if (kataKunci.isNotEmpty) {
        final cocokNama = produk.namaProduk.toLowerCase().contains(kataKunci);
        final cocokSku = produk.kodeSku.toLowerCase().contains(kataKunci);
        if (!cocokNama && !cocokSku) {
          return false;
        }
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Katalog Produk',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            Text(
              'Mode tampilan pelanggan (tanpa info modal/HPP)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: TemaAplikasi.teksRedup,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _pengontrolCari,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari produk di katalog...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _pengontrolCari.text.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _pengontrolCari.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.clear),
                      )
                    : null,
              ),
            ),
          ),
          if (daftarKategori.isNotEmpty) ...[
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: const Text('Semua'),
                      selected: _kategoriDipilihId == null,
                      onSelected: (_) =>
                          setState(() => _kategoriDipilihId = null),
                    ),
                  ),
                  for (final kategori in daftarKategori)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(kategori.namaKategori),
                        selected: _kategoriDipilihId == kategori.id,
                        onSelected: (terpilih) {
                          setState(() {
                            _kategoriDipilihId = terpilih ? kategori.id : null;
                          });
                        },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          Expanded(
            child: daftarTampil.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.storefront_outlined,
                          size: 48,
                          color: TemaAplikasi.teksRedup,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Katalog produk masih kosong',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: TemaAplikasi.teksUtama,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Produk yang Anda tambahkan dengan opsi "Tampilkan di Katalog" akan muncul otomatis di sini.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: TemaAplikasi.teksRedup,
                          ),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.72,
                        ),
                    itemCount: daftarTampil.length,
                    itemBuilder: (context, indeks) {
                      final produk = daftarTampil[indeks];
                      final ikon =
                          petaIkon[produk.kategoriId] ??
                          Icons.inventory_2_outlined;
                      return _KartuKatalogPelanggan(
                        produk: produk,
                        ikonKategori: ikon,
                        saatDitekan: () =>
                            _tampilkanDetailPelanggan(produk, ikon),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _KartuKatalogPelanggan extends StatelessWidget {
  final ProdukModel produk;
  final IconData ikonKategori;
  final VoidCallback saatDitekan;

  const _KartuKatalogPelanggan({
    required this.produk,
    required this.ikonKategori,
    required this.saatDitekan,
  });

  @override
  Widget build(BuildContext context) {
    final adaFoto = produk.pathFoto != null &&
        produk.pathFoto!.isNotEmpty &&
        File(produk.pathFoto!).existsSync();

    return EfekTekanHalus(
      child: Material(
        color: TemaAplikasi.permukaanKartu,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: saatDitekan,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: TemaAplikasi.garisBatas),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                    child: Container(
                      width: double.infinity,
                      color: TemaAplikasi.permukaanSekunder,
                      child: adaFoto
                          ? Image.file(
                              File(produk.pathFoto!),
                              fit: BoxFit.cover,
                            )
                          : Icon(
                              ikonKategori,
                              size: 38,
                              color: TemaAplikasi.primerHijau,
                            ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        produk.namaKategori ?? 'Umum',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: TemaAplikasi.teksRedup,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        produk.namaProduk,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: TemaAplikasi.teksUtama,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        FormatRupiah.formatNominal(produk.hargaJual),
                        style: TemaAplikasi.gayaAngka(
                          ukuran: 14.5,
                          tebal: FontWeight.w800,
                          warna: TemaAplikasi.primerHijau,
                        ),
                      ),
                      const SizedBox(height: 6),
                      LencanaStatusStok(produk: produk, tampilkanJumlah: false),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
