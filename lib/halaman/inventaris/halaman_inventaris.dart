import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../konfigurasi/tema_aplikasi.dart';
import '../../konfigurasi/transisi_halaman.dart';
import '../../layanan/layanan_ekspor_csv.dart';
import '../../layanan/layanan_inventaris.dart';
import '../../model/kategori_model.dart';
import '../../widget/kartu_produk.dart';
import 'halaman_detail_produk.dart';
import 'halaman_form_produk.dart';
import 'halaman_scan_barcode.dart';

/// Halaman daftar inventaris lengkap dengan pencarian, filter manual buatan user, scan QR, dan ekspor CSV.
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
      buatRuteTransisiHalus(
        const HalamanScanBarcode(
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
      Navigator.of(context).push(
        buatRuteTransisiHalus(
          HalamanDetailProduk(produkId: produkCocok.id!),
        ),
      );
      return;
    }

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
        buatRuteTransisiHalus(HalamanFormProduk(skuAwal: kodeTerbaca)),
      );
    }
  }

  Future<void> _bukaDialogTambahKategori() async {
    final pengontrolNama = TextEditingController();
    String ikonDipilih = 'lainnya';

    final simpan = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, aturState) => AlertDialog(
          title: const Text('Tambah Filter Kategori'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: pengontrolNama,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Nama Kategori',
                  hintText: 'Misal: Minuman / Aksesoris',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: ikonDipilih,
                decoration: const InputDecoration(labelText: 'Ikon'),
                items: const [
                  DropdownMenuItem(value: 'makanan', child: Text('Makanan')),
                  DropdownMenuItem(value: 'minuman', child: Text('Minuman')),
                  DropdownMenuItem(value: 'fashion', child: Text('Fashion')),
                  DropdownMenuItem(value: 'kerajinan', child: Text('Kerajinan')),
                  DropdownMenuItem(value: 'elektronik', child: Text('Elektronik')),
                  DropdownMenuItem(value: 'lainnya', child: Text('Umum / Lainnya')),
                ],
                onChanged: (nilai) {
                  if (nilai != null) {
                    aturState(() => ikonDipilih = nilai);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (simpan == true && pengontrolNama.text.trim().isNotEmpty && mounted) {
      await context.read<LayananInventaris>().tambahKategori(
            pengontrolNama.text.trim(),
            ikonDipilih,
          );
    }
    pengontrolNama.dispose();
  }

  Future<void> _konfirmasiHapusKategori(KategoriModel kategori) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Filter Kategori?'),
        content: Text(
          'Kategori "${kategori.namaKategori}" akan dihapus dari daftar filter. Produk di dalamnya tetap aman (menjadi tanpa kategori).',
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

    if (setuju == true && mounted && kategori.id != null) {
      await context.read<LayananInventaris>().hapusKategori(kategori.id!);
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
    final apakahBelumAdaProduk = layanan.daftarProduk.isEmpty;

    final petaIkonKategori = {
      for (final kategori in daftarKategori) kategori.id: kategori.ikonData,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventaris Barang'),
        actions: [
          if (!apakahBelumAdaProduk)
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
            buatRuteTransisiHalus(const HalamanFormProduk()),
          );
        },
        backgroundColor: TemaAplikasi.navyMerek,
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
                    backgroundColor: TemaAplikasi.navyMerek,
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

          // Baris chip filter manual buatan pengguna (tekan lama kategori untuk menghapus)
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
                    child: GestureDetector(
                      onLongPress: () => _konfirmasiHapusKategori(kategori),
                      child: FilterChip(
                        label: Text(kategori.namaKategori),
                        selected: layanan.kategoriTerpilihId == kategori.id,
                        onSelected: (terpilih) {
                          layanan.aturFilterKategori(
                            terpilih ? kategori.id : null,
                          );
                        },
                      ),
                    ),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.add, size: 16),
                  label: const Text('Filter Baru'),
                  onPressed: _bukaDialogTambahKategori,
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
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          children: [
                            const SizedBox(height: 84),
                            const Icon(
                              Icons.inventory_2_outlined,
                              size: 48,
                              color: TemaAplikasi.teksRedup,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              apakahBelumAdaProduk
                                  ? 'Inventaris masih kosong'
                                  : 'Tidak ada produk yang cocok',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: TemaAplikasi.teksUtama,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              apakahBelumAdaProduk
                                  ? 'Tekan tombol "+ Tambah Produk" di bawah untuk mulai mencatat barang Anda.'
                                  : 'Ubah kata kunci pencarian atau pilih filter "Semua".',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                color: TemaAplikasi.teksRedup,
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
                                  buatRuteTransisiHalus(
                                    HalamanDetailProduk(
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
