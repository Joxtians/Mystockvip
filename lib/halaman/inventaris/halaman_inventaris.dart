import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../konfigurasi/tema_aplikasi.dart';
import '../../layanan/layanan_ekspor_csv.dart';
import '../../layanan/layanan_inventaris.dart';
import '../../widget/kartu_produk.dart';
import 'halaman_detail_produk.dart';
import 'halaman_form_produk.dart';
import 'halaman_scan_barcode.dart';

/// Halaman daftar inventaris lengkap dengan pencarian, filter kategori, scan barcode, dan ekspor CSV.
class HalamanInventaris extends StatefulWidget {
  const HalamanInventaris({super.key});

  @override
  State<HalamanInventaris> createState() => _HalamanInventarisState();
}

class _HalamanInventarisState extends State<HalamanInventaris> {
  final TextEditingController _pengontrolCari = TextEditingController();

  @override
  void dispose() {
    _pengontrolCari.dispose();
    super.dispose();
  }

  Future<void> _pindaiDanCariProduk() async {
    final kodeTerbaca = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const HalamanScanBarcode(
          judulHalaman: 'Cari / Claim Produk via Scan',
        ),
      ),
    );

    if (kodeTerbaca == null || kodeTerbaca.isEmpty || !mounted) {
      return;
    }

    final layanan = context.read<LayananInventaris>();
    final produkCocok = await layanan.cariProdukLewatSku(kodeTerbaca);

    if (!mounted) {
      return;
    }

    if (produkCocok != null) {
      // Langsung buka halaman detail produk agar bisa cepat melakukan stok keluar/claim
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => HalamanDetailProduk(produkId: produkCocok.id!),
        ),
      );
      return;
    }

    // Jika SKU belum terdaftar, tawarkan untuk langsung mendaftarkannya
    final tambahBaru = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('SKU Belum Terdaftar'),
        content: Text(
          'Kode "$kodeTerbaca" belum ada di database lokal. '
          'Apakah Anda ingin mendaftarkan produk baru dengan kode ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Tutup'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Daftarkan Produk'),
          ),
        ],
      ),
    );

    if (tambahBaru == true && mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => HalamanFormProduk(skuAwal: kodeTerbaca),
        ),
      );
    }
  }

  Future<void> _eksporInventarisCsv() async {
    final layanan = context.read<LayananInventaris>();
    if (layanan.daftarProduk.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Belum ada data produk untuk diekspor.')),
      );
      return;
    }

    try {
      await LayananEksporCsv.eksporDanBagikanInventaris(layanan.daftarProduk);
    } catch (kesalahan) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengekspor CSV: $kesalahan')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final layanan = context.watch<LayananInventaris>();
    final daftarProduk = layanan.produkTersaring;
    final daftarKategori = layanan.daftarKategori;

    // Peta ikon kategori agar pencarian ikon tetap cepat dan rapi
    final petaIkonKategori = {
      for (final kategori in daftarKategori) kategori.id: kategori.ikonData,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventaris Barang'),
        actions: [
          IconButton(
            onPressed: _eksporInventarisCsv,
            tooltip: 'Ekspor Laporan CSV',
            icon: const Icon(Icons.file_download_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const HalamanFormProduk()),
          );
        },
        backgroundColor: TemaAplikasi.primerHijau,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Produk'),
      ),
      body: Column(
        children: [
          // Kolom pencarian + tombol scan barcode kamera
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _pengontrolCari,
                    onChanged: layanan.aturKataKunci,
                    decoration: InputDecoration(
                      hintText: 'Cari nama barang atau SKU...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _pengontrolCari.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _pengontrolCari.clear();
                                layanan.aturKataKunci('');
                              },
                              icon: const Icon(Icons.clear),
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _pindaiDanCariProduk,
                  tooltip: 'Scan Barcode / QR',
                  style: IconButton.styleFrom(
                    backgroundColor: TemaAplikasi.primerHijau,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(50, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.qr_code_scanner),
                ),
              ],
            ),
          ),

          // Baris chip filter kategori & filter stok menipis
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
                    selected:
                        layanan.kategoriTerpilihId == null &&
                        !layanan.hanyaStokMenipis,
                    onSelected: (_) {
                      layanan.aturFilterKategori(null);
                      layanan.aturFilterStokMenipis(false);
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: const Text('Stok Menipis'),
                    avatar: const Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color: TemaAplikasi.peringatanAmber,
                    ),
                    selected: layanan.hanyaStokMenipis,
                    onSelected: layanan.aturFilterStokMenipis,
                  ),
                ),
                for (final kategori in daftarKategori)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(kategori.namaKategori),
                      selected: layanan.kategoriTerpilihId == kategori.id,
                      onSelected: (terpilih) {
                        layanan.aturFilterKategori(terpilih ? kategori.id : null);
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Daftar kartu produk inventaris
          Expanded(
            child: RefreshIndicator(
              onRefresh: layanan.muatSemuaData,
              child: layanan.sedangMemuat && daftarProduk.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : daftarProduk.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 80),
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 48,
                              color: TemaAplikasi.teksRedup,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Tidak ada produk yang sesuai filter.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: TemaAplikasi.teksSekunder,
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                          itemCount: daftarProduk.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, indeks) {
                            final produk = daftarProduk[indeks];
                            return KartuProduk(
                              produk: produk,
                              ikonKategori:
                                  petaIkonKategori[produk.kategoriId] ??
                                  Icons.inventory_2_outlined,
                              saatDitekan: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => HalamanDetailProduk(
                                      produkId: produk.id!,
                                    ),
                                  ),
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
