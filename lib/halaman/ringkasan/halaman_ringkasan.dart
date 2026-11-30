import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../konfigurasi/format_rupiah.dart';
import '../../konfigurasi/tema_aplikasi.dart';
import '../../konfigurasi/transisi_halaman.dart';
import '../../layanan/layanan_ekspor_csv.dart';
import '../../layanan/layanan_inventaris.dart';
import '../../widget/kartu_ringkasan_kpi.dart';
import '../../widget/lencana_status_stok.dart';
import '../../widget/logo_mystockvip.dart';
import '../inventaris/halaman_detail_produk.dart';
import '../inventaris/halaman_form_produk.dart';

/// Halaman beranda (Dashboard Ringkasan) yang bersih dan menampilkan data sesuai input pengguna.
class HalamanRingkasan extends StatelessWidget {
  final ValueChanged<int> saatPindahTab;

  const HalamanRingkasan({
    super.key,
    required this.saatPindahTab,
  });

  Future<void> _eksporRiwayatCsv(BuildContext context) async {
    final layanan = context.read<LayananInventaris>();
    if (layanan.daftarRiwayat.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Belum ada riwayat mutasi stok untuk diekspor.'),
        ),
      );
      return;
    }

    try {
      await LayananEksporCsv.eksporDanBagikanRiwayat(layanan.daftarRiwayat);
    } catch (kesalahan) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengekspor riwayat CSV: $kesalahan')),
        );
      }
    }
  }

  Future<void> _konfirmasiResetSemuaData(BuildContext context) async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kosongkan Semua Data?'),
        content: const Text(
          'Seluruh produk, kategori, rincian HPP, dan riwayat mutasi di perangkat ini akan dihapus agar aplikasi kembali bersih dari nol.',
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
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );

    if (setuju == true && context.mounted) {
      await context.read<LayananInventaris>().resetSemuaData();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Seluruh data lokal berhasil dikosongkan.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final layanan = context.watch<LayananInventaris>();
    final produkMenipis = layanan.daftarProdukMenipis;
    final riwayatTerbaru = layanan.daftarRiwayat.take(6).toList();
    final apakahMasihKosong = layanan.daftarProduk.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            LogoMyStockVip(ukuran: 36),
            SizedBox(width: 10),
            WordmarkMyStockVip(tampilkanSubjudul: true),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Menu Ringkasan',
            onSelected: (pilihan) {
              if (pilihan == 'ekspor') {
                _eksporRiwayatCsv(context);
              } else if (pilihan == 'reset') {
                _konfirmasiResetSemuaData(context);
              }
            },
            itemBuilder: (ctx) => const [
              PopupMenuItem(
                value: 'ekspor',
                child: Row(
                  children: [
                    Icon(Icons.file_download_outlined, size: 20),
                    SizedBox(width: 10),
                    Text('Ekspor Riwayat CSV'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'reset',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_sweep_outlined,
                      size: 20,
                      color: TemaAplikasi.bahayaMerah,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Kosongkan Semua Data',
                      style: TextStyle(color: TemaAplikasi.bahayaMerah),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: layanan.muatSemuaData,
        child: layanan.sedangMemuat && apakahMasihKosong
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  // Grid 2x2 Kartu KPI Utama
                  GridView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          mainAxisExtent: 124,
                        ),
                    children: [
                      KartuRingkasanKpi(
                        judul: 'Nilai Aset Stok',
                        nilaiUtama: FormatRupiah.formatNominal(
                          layanan.totalNilaiAsetStok,
                        ),
                        keterangan: 'Total modal HPP',
                        ikon: Icons.account_balance_wallet_outlined,
                        warnaAksen: TemaAplikasi.primerHijau,
                        warnaLatarIkon: TemaAplikasi.hijauLembut,
                        saatDitekan: () => saatPindahTab(1),
                      ),
                      KartuRingkasanKpi(
                        judul: 'Estimasi Laba',
                        nilaiUtama: FormatRupiah.formatNominal(
                          layanan.totalEstimasiLaba,
                        ),
                        keterangan: 'Dari penjualan keluar',
                        ikon: Icons.trending_up_rounded,
                        warnaAksen: TemaAplikasi.primerHijau,
                        warnaLatarIkon: TemaAplikasi.hijauLembut,
                      ),
                      KartuRingkasanKpi(
                        judul: 'Total Produk',
                        nilaiUtama: '${layanan.jumlahProdukAktif} SKU',
                        keterangan:
                            '${layanan.daftarKategori.length} kategori dibuat',
                        ikon: Icons.inventory_2_outlined,
                        warnaAksen: TemaAplikasi.teksSekunder,
                        warnaLatarIkon: TemaAplikasi.permukaanSekunder,
                        saatDitekan: () => saatPindahTab(1),
                      ),
                      KartuRingkasanKpi(
                        judul: 'Perlu Restock',
                        nilaiUtama: '${produkMenipis.length} Item',
                        keterangan: produkMenipis.isEmpty
                            ? 'Tidak ada peringatan'
                            : 'Sentuh batas minimum',
                        ikon: Icons.warning_amber_rounded,
                        warnaAksen: produkMenipis.isEmpty
                            ? TemaAplikasi.primerHijau
                            : TemaAplikasi.aksenTerakota,
                        warnaLatarIkon: produkMenipis.isEmpty
                            ? TemaAplikasi.hijauLembut
                            : TemaAplikasi.terakotaLembut,
                        saatDitekan: () {
                          layanan.aturFilterStokMenipis(true);
                          saatPindahTab(1);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  if (apakahMasihKosong)
                    _kartuMulaiKosong(context)
                  else ...[
                    if (produkMenipis.isNotEmpty) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Perlu Segera Restock',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: TemaAplikasi.teksUtama,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              layanan.aturFilterStokMenipis(true);
                              saatPindahTab(1);
                            },
                            child: const Text('Lihat Semua'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Material(
                        color: TemaAplikasi.permukaanKartu,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: TemaAplikasi.garisBatas),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            for (int i = 0; i < produkMenipis.length; i++) ...[
                              if (i > 0) const Divider(),
                              ListTile(
                                onTap: () {
                                  Navigator.of(context).push(
                                    buatRuteTransisiHalus(
                                      HalamanDetailProduk(
                                        produkId: produkMenipis[i].id!,
                                      ),
                                    ),
                                  );
                                },
                                title: Text(
                                  produkMenipis[i].namaProduk,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14.5,
                                  ),
                                ),
                                subtitle: Text(
                                  'Min. ${produkMenipis[i].stokMinimum} ${produkMenipis[i].satuan} • ${produkMenipis[i].kodeSku}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                trailing: LencanaStatusStok(
                                  produk: produkMenipis[i],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                    ],
                    if (riwayatTerbaru.isNotEmpty) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Aktivitas Mutasi Terbaru',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: TemaAplikasi.teksUtama,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _eksporRiwayatCsv(context),
                            icon: const Icon(Icons.table_view_outlined, size: 18),
                            label: const Text('Ekspor CSV'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        decoration: BoxDecoration(
                          color: TemaAplikasi.permukaanKartu,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: TemaAplikasi.garisBatas),
                        ),
                        child: Column(
                          children: [
                            for (int i = 0; i < riwayatTerbaru.length; i++) ...[
                              if (i > 0) const Divider(),
                              _barisRiwayat(riwayatTerbaru[i]),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ],
              ),
      ),
    );
  }

  Widget _kartuMulaiKosong(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: TemaAplikasi.permukaanKartu,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TemaAplikasi.garisBatas),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: TemaAplikasi.navyLembut,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 28,
              color: TemaAplikasi.navyMerek,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Belum ada data inventaris',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: TemaAplikasi.teksUtama,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tambahkan produk pertama Anda secara manual. Semua stok, HPP, QR, dan katalog tersimpan otomatis 100% offline di perangkat ini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: TemaAplikasi.teksRedup,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                buatRuteTransisiHalus(const HalamanFormProduk()),
              );
            },
            icon: const Icon(Icons.add),
            label: const Text('Tambah Produk Pertama'),
          ),
        ],
      ),
    );
  }

  Widget _barisRiwayat(dynamic item) {
    final bool apakahKeluar = item.jenisTransaksi == 'KELUAR';
    final bool apakahMasuk = item.jenisTransaksi == 'MASUK';

    final Color warnaStatus = apakahMasuk
        ? TemaAplikasi.primerHijau
        : (apakahKeluar ? TemaAplikasi.aksenTerakota : TemaAplikasi.teksSekunder);

    final String simbolJumlah = apakahMasuk ? '+' : (apakahKeluar ? '-' : '±');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: apakahMasuk
                  ? TemaAplikasi.hijauLembut
                  : TemaAplikasi.terakotaLembut,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              apakahMasuk
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              size: 18,
              color: warnaStatus,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.namaProduk ?? 'Produk #${item.produkId}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: TemaAplikasi.teksUtama,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.jenisTransaksi} • ${FormatRupiah.formatTanggalIndonesia(item.tanggalTransaksi)}',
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
                '$simbolJumlah${item.jumlah}',
                style: TemaAplikasi.gayaAngka(
                  ukuran: 14.5,
                  tebal: FontWeight.w800,
                  warna: warnaStatus,
                ),
              ),
              if (apakahKeluar && item.estimasiLaba > 0)
                Text(
                  '+${FormatRupiah.formatNominal(item.estimasiLaba)}',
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
