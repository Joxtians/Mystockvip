import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../konfigurasi/format_rupiah.dart';
import '../../konfigurasi/tema_aplikasi.dart';
import '../../konfigurasi/transisi_halaman.dart';
import '../../layanan/layanan_inventaris.dart';
import '../../model/produk_model.dart';
import '../../widget/lencana_status_stok.dart';
import 'halaman_detail_produk.dart';

/// Laman khusus untuk menerima stok masuk atau mencatat stok keluar langsung setelah Scan QR.
class HalamanMutasiStokQr extends StatefulWidget {
  final int produkId;
  final String jenisTransaksi;

  const HalamanMutasiStokQr({
    super.key,
    required this.produkId,
    required this.jenisTransaksi,
  });

  @override
  State<HalamanMutasiStokQr> createState() => _HalamanMutasiStokQrState();
}

class _HalamanMutasiStokQrState extends State<HalamanMutasiStokQr> {
  final _kunciForm = GlobalKey<FormState>();
  final _pengontrolJumlah = TextEditingController(text: '1');
  final _pengontrolCatatan = TextEditingController();

  bool _sedangMenyimpan = false;
  String? _pesanGalat;

  bool get _apakahStokMasuk => widget.jenisTransaksi == 'MASUK';

  int get _jumlahSaatIni => int.tryParse(_pengontrolJumlah.text.trim()) ?? 0;

  @override
  void dispose() {
    _pengontrolJumlah.dispose();
    _pengontrolCatatan.dispose();
    super.dispose();
  }

  void _aturJumlah(int nilaiBaru, int stokTersedia) {
    int nilaiTerbatas = nilaiBaru < 1 ? 1 : nilaiBaru;
    if (!_apakahStokMasuk && stokTersedia > 0 && nilaiTerbatas > stokTersedia) {
      nilaiTerbatas = stokTersedia;
    }

    final teksBaru = nilaiTerbatas.toString();
    _pengontrolJumlah.value = TextEditingValue(
      text: teksBaru,
      selection: TextSelection.collapsed(offset: teksBaru.length),
    );
    setState(() {
      _pesanGalat = null;
    });
  }

  void _tambahJumlahCepat(int tambahan, int stokTersedia) {
    final dasar = _jumlahSaatIni > 0 ? _jumlahSaatIni : 0;
    _aturJumlah(dasar + tambahan, stokTersedia);
  }

  void _pilihSemuaTeksJumlah() {
    _pengontrolJumlah.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _pengontrolJumlah.text.length,
    );
  }

  Future<void> _simpanMutasiStok(ProdukModel produk) async {
    if (!_kunciForm.currentState!.validate()) {
      return;
    }

    final jumlah = _jumlahSaatIni;
    final catatanBersih = _pengontrolCatatan.text.trim();
    final catatanFinal = catatanBersih.isNotEmpty
        ? catatanBersih
        : (_apakahStokMasuk
              ? 'Terima stok masuk via Scan QR'
              : 'Stok keluar via Scan QR');

    setState(() {
      _sedangMenyimpan = true;
      _pesanGalat = null;
    });

    try {
      await context.read<LayananInventaris>().prosesMutasiStok(
        produkId: produk.id!,
        jenisTransaksi: widget.jenisTransaksi,
        jumlah: jumlah,
        catatan: catatanFinal,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _sedangMenyimpan = false;
      });

      final stokSesudah = _apakahStokMasuk
          ? produk.stokSaatIni + jumlah
          : produk.stokSaatIni - jumlah;

      final aksiBerikutnya = await _tampilkanKonfirmasiSukses(
        produk: produk,
        jumlahMutasi: jumlah,
        stokSesudah: stokSesudah,
      );

      if (mounted) {
        Navigator.of(context).pop(aksiBerikutnya ?? 'selesai');
      }
    } catch (kesalahan) {
      if (mounted) {
        setState(() {
          _pesanGalat = kesalahan.toString().replaceFirst('Exception: ', '');
          _sedangMenyimpan = false;
        });
      }
    }
  }

  Future<String?> _tampilkanKonfirmasiSukses({
    required ProdukModel produk,
    required int jumlahMutasi,
    required int stokSesudah,
  }) {
    final warnaAksen = _apakahStokMasuk
        ? TemaAplikasi.primerHijau
        : TemaAplikasi.aksenTerakota;
    final warnaLembut = _apakahStokMasuk
        ? TemaAplikasi.hijauLembut
        : TemaAplikasi.terakotaLembut;
    final tandaMutasi = _apakahStokMasuk ? '+' : '-';

    return showModalBottomSheet<String>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: TemaAplikasi.permukaanKartu,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: warnaLembut,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle_outline,
                  color: warnaAksen,
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _apakahStokMasuk
                    ? 'Stok Masuk Diterima'
                    : 'Stok Keluar Tercatat',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: TemaAplikasi.teksUtama,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${produk.namaProduk} ($tandaMutasi$jumlahMutasi ${produk.satuan})',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: TemaAplikasi.teksSekunder,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: TemaAplikasi.latarUtama,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: TemaAplikasi.garisBatas),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Stok Tersedia Sekarang',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: TemaAplikasi.teksSekunder,
                      ),
                    ),
                    Text(
                      '$stokSesudah ${produk.satuan}',
                      style: TemaAplikasi.gayaAngka(
                        ukuran: 16,
                        tebal: FontWeight.w800,
                        warna: warnaAksen,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop('selesai'),
                      child: const Text('Selesai'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(ctx).pop('scan_lagi'),
                      style: FilledButton.styleFrom(backgroundColor: warnaAksen),
                      icon: const Icon(Icons.qr_code_scanner, size: 18),
                      label: const Text('Scan QR Lagi'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kolomRingkasanStok({
    required String label,
    required String nilai,
    required Color warnaNilai,
  }) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: TemaAplikasi.teksRedup,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            nilai,
            textAlign: TextAlign.center,
            style: TemaAplikasi.gayaAngka(
              ukuran: 16,
              tebal: FontWeight.w800,
              warna: warnaNilai,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final layanan = context.watch<LayananInventaris>();
    final hasilCari =
        layanan.daftarProduk.where((p) => p.id == widget.produkId).toList();

    if (hasilCari.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            _apakahStokMasuk ? 'Terima Stok Masuk' : 'Catat Stok Keluar',
          ),
        ),
        body: const Center(child: Text('Produk tidak ditemukan.')),
      );
    }

    final produk = hasilCari.first;
    final adaFoto =
        produk.pathFoto != null &&
        produk.pathFoto!.isNotEmpty &&
        File(produk.pathFoto!).existsSync();

    final warnaAksen = _apakahStokMasuk
        ? TemaAplikasi.primerHijau
        : TemaAplikasi.aksenTerakota;
    final warnaLembut = _apakahStokMasuk
        ? TemaAplikasi.hijauLembut
        : TemaAplikasi.terakotaLembut;

    final jumlahPratinjau = _jumlahSaatIni;
    final stokSesudah = _apakahStokMasuk
        ? produk.stokSaatIni + jumlahPratinjau
        : produk.stokSaatIni - jumlahPratinjau;
    final stokKeluarHabis = !_apakahStokMasuk && produk.stokSaatIni <= 0;

    final nilaiKeuanganPratinjau = _apakahStokMasuk
        ? produk.hargaHpp * jumlahPratinjau
        : produk.labaPerUnit * jumlahPratinjau;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _apakahStokMasuk ? 'Terima Stok Masuk' : 'Catat Stok Keluar',
        ),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                buatRuteTransisiHalus(HalamanDetailProduk(produkId: produk.id!)),
              );
            },
            tooltip: 'Detail Produk',
            icon: const Icon(Icons.info_outline),
          ),
        ],
      ),
      body: Form(
        key: _kunciForm,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            // Penanda mode transaksi QR yang sedang dikunci
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: warnaLembut,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    _apakahStokMasuk
                        ? Icons.move_to_inbox_outlined
                        : Icons.outbox_outlined,
                    color: warnaAksen,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _apakahStokMasuk
                          ? 'Mode Scan: Penerimaan Stok Baru (Restock)'
                          : 'Mode Scan: Pencatatan Barang Keluar / Terjual',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: warnaAksen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Kartu identitas produk hasil scan QR
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: TemaAplikasi.permukaanKartu,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: TemaAplikasi.garisBatas),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 56,
                      height: 56,
                      color: TemaAplikasi.permukaanSekunder,
                      child: adaFoto
                          ? Image.file(
                              File(produk.pathFoto!),
                              fit: BoxFit.cover,
                            )
                          : Icon(
                              Icons.inventory_2_outlined,
                              color: warnaAksen,
                              size: 26,
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          produk.namaProduk,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: TemaAplikasi.teksUtama,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${produk.kodeSku} • ${produk.namaKategori ?? 'Umum'}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: TemaAplikasi.teksRedup,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  LencanaStatusStok(produk: produk),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Panel perhitungan stok baru otomatis secara real-time
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: TemaAplikasi.permukaanKartu,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: TemaAplikasi.garisBatas),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      _kolomRingkasanStok(
                        label: 'Stok Saat Ini',
                        nilai: '${produk.stokSaatIni} ${produk.satuan}',
                        warnaNilai: TemaAplikasi.teksUtama,
                      ),
                      Text(
                        _apakahStokMasuk ? '+' : '−',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: warnaAksen,
                        ),
                      ),
                      _kolomRingkasanStok(
                        label: _apakahStokMasuk ? 'Masuk' : 'Keluar',
                        nilai: '$jumlahPratinjau ${produk.satuan}',
                        warnaNilai: warnaAksen,
                      ),
                      const Text(
                        '=',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: TemaAplikasi.teksRedup,
                        ),
                      ),
                      _kolomRingkasanStok(
                        label: _apakahStokMasuk
                            ? 'Total Stok Baru'
                            : 'Sisa Stok',
                        nilai: '$stokSesudah ${produk.satuan}',
                        warnaNilai: stokSesudah < 0
                            ? TemaAplikasi.bahayaMerah
                            : warnaAksen,
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _apakahStokMasuk
                            ? 'Estimasi Nilai Modal Masuk'
                            : 'Estimasi Laba Penjualan',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: TemaAplikasi.teksSekunder,
                        ),
                      ),
                      Text(
                        FormatRupiah.formatNominal(nilaiKeuanganPratinjau),
                        style: TemaAplikasi.gayaAngka(
                          ukuran: 15,
                          tebal: FontWeight.w800,
                          warna: warnaAksen,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (stokKeluarHabis) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: TemaAplikasi.merahLembut,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Stok produk sedang habis (0 ${produk.satuan}). Tidak dapat mencatat stok keluar.',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: TemaAplikasi.bahayaMerah,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Bagian input jumlah dengan stepper dan tombol cepat
            Text(
              _apakahStokMasuk
                  ? 'Jumlah Stok Baru Masuk (${produk.satuan})'
                  : 'Jumlah Stok Keluar (${produk.satuan})',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: TemaAplikasi.teksUtama,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OutlinedButton(
                  onPressed: jumlahPratinjau <= 1 || stokKeluarHabis
                      ? null
                      : () => _aturJumlah(
                          jumlahPratinjau - 1,
                          produk.stokSaatIni,
                        ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(52, 52),
                    padding: EdgeInsets.zero,
                  ),
                  child: const Icon(Icons.remove),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _pengontrolJumlah,
                    enabled: !stokKeluarHabis,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: TemaAplikasi.gayaAngka(
                      ukuran: 20,
                      tebal: FontWeight.w800,
                      warna: TemaAplikasi.teksUtama,
                    ),
                    onTap: _pilihSemuaTeksJumlah,
                    onChanged: (_) => setState(() => _pesanGalat = null),
                    validator: (nilai) {
                      final angka = int.tryParse((nilai ?? '').trim());
                      if (angka == null || angka <= 0) {
                        return 'Jumlah harus lebih dari 0';
                      }
                      if (!_apakahStokMasuk && angka > produk.stokSaatIni) {
                        return 'Melebihi stok (${produk.stokSaatIni} ${produk.satuan})';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed:
                      stokKeluarHabis ||
                          (!_apakahStokMasuk &&
                              jumlahPratinjau >= produk.stokSaatIni)
                      ? null
                      : () => _aturJumlah(
                          jumlahPratinjau + 1,
                          produk.stokSaatIni,
                        ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(52, 52),
                    padding: EdgeInsets.zero,
                  ),
                  child: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tambahan in const [1, 5, 10, 20])
                  ActionChip(
                    label: Text('+$tambahan'),
                    onPressed: stokKeluarHabis
                        ? null
                        : () =>
                              _tambahJumlahCepat(tambahan, produk.stokSaatIni),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _pengontrolCatatan,
              decoration: InputDecoration(
                labelText: 'Catatan (opsional)',
                hintText: _apakahStokMasuk
                    ? 'Contoh: Restock dari supplier / nomor nota'
                    : 'Contoh: Terjual ke pelanggan',
                prefixIcon: const Icon(Icons.notes_outlined),
              ),
            ),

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
            const SizedBox(height: 20),

            // Tombol utama aksi mutasi stok
            FilledButton.icon(
              onPressed: _sedangMenyimpan || stokKeluarHabis
                  ? null
                  : () => _simpanMutasiStok(produk),
              style: FilledButton.styleFrom(
                backgroundColor: warnaAksen,
                minimumSize: const Size(double.infinity, 50),
              ),
              icon: _sedangMenyimpan
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      _apakahStokMasuk
                          ? Icons.check_circle_outline
                          : Icons.outbox_outlined,
                    ),
              label: Text(
                _apakahStokMasuk ? 'Terima Stok Masuk' : 'Catat Stok Keluar',
              ),
            ),
            const SizedBox(height: 8),

            // Tautan sekunder ke halaman detail lengkap produk
            TextButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  buatRuteTransisiHalus(
                    HalamanDetailProduk(produkId: produk.id!),
                  ),
                );
              },
              icon: const Icon(Icons.visibility_outlined, size: 18),
              label: const Text('Lihat Detail Produk'),
            ),
          ],
        ),
      ),
    );
  }
}
