import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../konfigurasi/format_rupiah.dart';
import '../../konfigurasi/tema_aplikasi.dart';
import '../../layanan/layanan_ekspor_csv.dart';
import '../../layanan/layanan_inventaris.dart';
import '../../widget/kartu_ringkasan_kpi.dart';
import '../../widget/lencana_status_stok.dart';
import '../inventaris/halaman_detail_produk.dart';

/// Halaman beranda (Dashboard Ringkasan) yang menampilkan KPI aset, laba, peringatan restock, dan mutasi terbaru.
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

  @override
  Widget build(BuildContext context) {
    final layanan = context.watch<LayananInventaris>();
    final produkMenipis = layanan.daftarProdukMenipis;
    final riwayatTerbaru = layanan.daftarRiwayat.take(6).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'MyStockVIP',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            Text(
              'Ringkasan Inventaris & Laba Lokal',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: TemaAplikasi.teksRedup,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => _eksporRiwayatCsv(context),
            tooltip: 'Ekspor Riwayat Mutasi & Laba (CSV)',
            icon: const Icon(Icons.file_download_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: layanan.muatSemuaData,
        child: layanan.sedangMemuat && layanan.daftarProduk.isEmpty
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
                        keterangan: 'Berdasarkan total HPP',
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
                            '${layanan.daftarKategori.length} kategori aktif',
                        ikon: Icons.inventory_2_outlined,
                        warnaAksen: TemaAplikasi.teksSekunder,
                        warnaLatarIkon: TemaAplikasi.permukaanSekunder,
                        saatDitekan: () => saatPindahTab(1),
                      ),
                      KartuRingkasanKpi(
                        judul: 'Perlu Restock',
                        nilaiUtama: '${produkMenipis.length} Item',
                        keterangan: produkMenipis.isEmpty
                            ? 'Semua stok aman'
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

                  // Bagian Peringatan Barang Perlu Restock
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
                      if (produkMenipis.isNotEmpty)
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
                  if (produkMenipis.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: TemaAplikasi.permukaanKartu,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: TemaAplikasi.garisBatas),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            color: TemaAplikasi.primerHijau,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Semua stok barang berada di atas batas minimum.',
                              style: TextStyle(
                                color: TemaAplikasi.teksSekunder,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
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
                                  MaterialPageRoute(
                                    builder: (_) => HalamanDetailProduk(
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

                  // Bagian Mutasi Stok Terbaru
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
                  if (riwayatTerbaru.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: TemaAplikasi.permukaanKartu,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: TemaAplikasi.garisBatas),
                      ),
                      child: const Text(
                        'Belum ada riwayat mutasi stok barang.',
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
                          for (int i = 0; i < riwayatTerbaru.length; i++) ...[
                            if (i > 0) const Divider(),
                            _barisRiwayat(riwayatTerbaru[i]),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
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
