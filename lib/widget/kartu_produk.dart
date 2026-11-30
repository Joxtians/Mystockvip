import 'dart:io';

import 'package:flutter/material.dart';

import '../konfigurasi/format_rupiah.dart';
import '../konfigurasi/tema_aplikasi.dart';
import '../model/produk_model.dart';
import 'efek_tekan_halus.dart';
import 'lencana_status_stok.dart';

/// Kartu tampilan satu produk pada daftar Inventaris lengkap dengan HPP, harga jual, dan stok.
class KartuProduk extends StatelessWidget {
  final ProdukModel produk;
  final IconData ikonKategori;
  final VoidCallback saatDitekan;

  const KartuProduk({
    super.key,
    required this.produk,
    required this.ikonKategori,
    required this.saatDitekan,
  });

  @override
  Widget build(BuildContext context) {
    final adaFoto =
        produk.pathFoto != null &&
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
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: TemaAplikasi.garisBatas),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Thumbnail foto lokal atau ikon kategori
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 72,
                    height: 72,
                    color: TemaAplikasi.permukaanSekunder,
                    child: adaFoto
                        ? Image.file(
                            File(produk.pathFoto!),
                            fit: BoxFit.cover,
                          )
                        : Icon(
                            ikonKategori,
                            size: 30,
                            color: TemaAplikasi.primerHijau,
                          ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              produk.namaProduk,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: TemaAplikasi.teksUtama,
                                height: 1.25,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          LencanaStatusStok(produk: produk),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${produk.kodeSku} • ${produk.namaKategori ?? 'Umum'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: TemaAplikasi.teksRedup,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Divider(),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'HPP / Modal',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: TemaAplikasi.teksRedup,
                                ),
                              ),
                              Text(
                                FormatRupiah.formatNominal(produk.hargaHpp),
                                style: TemaAplikasi.gayaAngka(
                                  ukuran: 13.5,
                                  tebal: FontWeight.w600,
                                  warna: TemaAplikasi.teksSekunder,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Jual (Margin ${FormatRupiah.formatPersen(produk.persenMargin)})',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: TemaAplikasi.teksRedup,
                                ),
                              ),
                              Text(
                                FormatRupiah.formatNominal(produk.hargaJual),
                                style: TemaAplikasi.gayaAngka(
                                  ukuran: 14.5,
                                  tebal: FontWeight.w800,
                                  warna: TemaAplikasi.primerHijau,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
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
