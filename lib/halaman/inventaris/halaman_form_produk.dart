import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as jalur;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../konfigurasi/format_rupiah.dart';
import '../../konfigurasi/tema_aplikasi.dart';
import '../../konfigurasi/transisi_halaman.dart';
import '../../layanan/layanan_ekspor_csv.dart';
import '../../layanan/layanan_inventaris.dart';
import '../../model/komponen_hpp_model.dart';
import '../../model/produk_model.dart';
import '../kalkulator/halaman_kalkulator_hpp.dart';
import 'halaman_edit_foto.dart';
import 'halaman_mutasi_stok_qr.dart';
import 'halaman_scan_barcode.dart';

/// Halaman formulir untuk menambah produk baru atau mengubah data produk yang sudah ada.
class HalamanFormProduk extends StatefulWidget {
  final ProdukModel? produkEdit;
  final String? skuAwal;

  const HalamanFormProduk({
    super.key,
    this.produkEdit,
    this.skuAwal,
  });

  @override
  State<HalamanFormProduk> createState() => _HalamanFormProdukState();
}

class _HalamanFormProdukState extends State<HalamanFormProduk> {
  final _kunciForm = GlobalKey<FormState>();
  final _kunciQr = GlobalKey();
  final _pemilihGambar = ImagePicker();

  late TextEditingController _pengontrolSku;
  late TextEditingController _pengontrolNama;
  late TextEditingController _pengontrolDeskripsi;
  late TextEditingController _pengontrolSatuan;
  late TextEditingController _pengontrolStok;
  late TextEditingController _pengontrolStokMinimum;

  int? _kategoriTerpilihId;
  String? _pathFotoLokal;
  bool _tampilDiKatalog = true;
  bool _sedangMenyimpan = false;

  // Data harga yang dihitung dari halaman Kalkulator HPP & Margin
  double? _hargaBeliAwal;
  double? _hargaHpp;
  double? _hargaJual;
  List<KomponenHppModel> _daftarKomponenHpp = [];

  bool get _apakahModeEdit => widget.produkEdit != null;

  @override
  void initState() {
    super.initState();
    final produk = widget.produkEdit;
    _pengontrolSku = TextEditingController(
      text: produk?.kodeSku ?? widget.skuAwal ?? '',
    );
    _pengontrolNama = TextEditingController(text: produk?.namaProduk ?? '');
    _pengontrolDeskripsi = TextEditingController(text: produk?.deskripsi ?? '');
    _pengontrolSatuan = TextEditingController(text: produk?.satuan ?? 'pcs');
    _pengontrolStok = TextEditingController(
      text: produk != null ? produk.stokSaatIni.toString() : '',
    );
    _pengontrolStokMinimum = TextEditingController(
      text: (produk?.stokMinimum ?? 5).toString(),
    );

    _pathFotoLokal = produk?.pathFoto;
    _tampilDiKatalog = produk?.tampilDiKatalog ?? true;
    _kategoriTerpilihId = produk?.kategoriId;

    if (produk != null) {
      _hargaBeliAwal = produk.hargaBeliAwal;
      _hargaHpp = produk.hargaHpp;
      _hargaJual = produk.hargaJual;
      _muatKomponenHppAwal(produk.id!);
    }
  }

  Future<void> _muatKomponenHppAwal(int produkId) async {
    final komponen = await context.read<LayananInventaris>().ambilKomponenHpp(
      produkId,
    );
    if (mounted) {
      setState(() {
        _daftarKomponenHpp = komponen;
      });
    }
  }

  @override
  void dispose() {
    _pengontrolSku.dispose();
    _pengontrolNama.dispose();
    _pengontrolDeskripsi.dispose();
    _pengontrolSatuan.dispose();
    _pengontrolStok.dispose();
    _pengontrolStokMinimum.dispose();
    super.dispose();
  }

  Future<void> _pilihFotoProduk(ImageSource sumber) async {
    try {
      final berkasDipilih = await _pemilihGambar.pickImage(
        source: sumber,
        maxWidth: 1200,
        imageQuality: 85,
      );

      if (berkasDipilih == null) {
        return;
      }

      // Salin gambar ke folder dokumen aplikasi agar tidak terhapus oleh cache OS
      final folderDokumen = await getApplicationDocumentsDirectory();
      final namaBerkas =
          'produk_${DateTime.now().millisecondsSinceEpoch}${jalur.extension(berkasDipilih.path)}';
      final tujuanPath = jalur.join(folderDokumen.path, namaBerkas);
      final berkasTersimpan = await File(berkasDipilih.path).copy(tujuanPath);

      if (!mounted) {
        return;
      }

      // Buka editor foto agar pengguna bisa langsung memotong/memutar foto sebelum disimpan
      final hasilEdit = await _bukaEditorFoto(berkasTersimpan.path);
      setState(() {
        _pathFotoLokal = hasilEdit ?? berkasTersimpan.path;
      });
    } catch (kesalahan) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengambil foto: $kesalahan')),
        );
      }
    }
  }

  Future<String?> _bukaEditorFoto(String pathFoto) async {
    final pathBaru = await Navigator.of(context).push<String>(
      buatRuteTransisiHalus(HalamanEditFoto(pathFotoAsli: pathFoto)),
    );
    if (pathBaru != null && pathBaru.isNotEmpty && mounted) {
      setState(() {
        _pathFotoLokal = pathBaru;
      });
    }
    return pathBaru;
  }

  void _tampilkanPilihanSumberFoto() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.pop(ctx);
                _pilihFotoProduk(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Ambil Foto dengan Kamera'),
              onTap: () {
                Navigator.pop(ctx);
                _pilihFotoProduk(ImageSource.camera);
              },
            ),
            if (_pathFotoLokal != null && File(_pathFotoLokal!).existsSync())
              ListTile(
                leading: const Icon(Icons.crop_rotate),
                title: const Text('Edit / Potong Foto Saat Ini'),
                onTap: () {
                  Navigator.pop(ctx);
                  _bukaEditorFoto(_pathFotoLokal!);
                },
              ),
            if (_pathFotoLokal != null)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: TemaAplikasi.bahayaMerah,
                ),
                title: const Text(
                  'Hapus Foto',
                  style: TextStyle(color: TemaAplikasi.bahayaMerah),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _pathFotoLokal = null);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pindaiBarcodeKeSku() async {
    final hasilScan = await Navigator.of(context).push<String>(
      buatRuteTransisiHalus(
        const HalamanScanBarcode(
          judulHalaman: 'Scan Barcode / QR untuk SKU',
        ),
      ),
    );

    if (hasilScan == null || hasilScan.isEmpty || !mounted) {
      return;
    }

    // Jika sedang tambah produk baru dan SKU sudah terdaftar, tawarkan langsung terima stok masuk
    if (!_apakahModeEdit) {
      final layanan = context.read<LayananInventaris>();
      final produkTerdaftar = await layanan.cariProdukLewatSku(hasilScan);

      if (produkTerdaftar != null && mounted) {
        final lanjutTerimaStok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Produk Sudah Terdaftar'),
            content: Text(
              'Kode "$hasilScan" sudah dimiliki oleh "${produkTerdaftar.namaProduk}" '
              '(stok saat ini: ${produkTerdaftar.stokSaatIni} ${produkTerdaftar.satuan}). '
              'Ingin langsung menerima stok masuk?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Terima Stok Masuk'),
              ),
            ],
          ),
        );

        if (lanjutTerimaStok == true && mounted) {
          await Navigator.of(context).pushReplacement(
            buatRuteTransisiHalus(
              HalamanMutasiStokQr(
                produkId: produkTerdaftar.id!,
                jenisTransaksi: 'MASUK',
              ),
            ),
          );
          return;
        }
        return;
      }
    }

    if (mounted) {
      setState(() {
        _pengontrolSku.text = hasilScan;
      });
    }
  }

  Future<void> _bagikanGambarQr() async {
    final kodeSku = _pengontrolSku.text.trim();
    if (kodeSku.isEmpty) {
      return;
    }
    try {
      await LayananEksporCsv.bagikanGambarWidgetQr(
        kunciWidgetQr: _kunciQr,
        kodeSku: kodeSku,
        namaProduk: _pengontrolNama.text,
      );
    } catch (kesalahan) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membagikan QR: $kesalahan')),
        );
      }
    }
  }

  Future<void> _tambahKategoriBaru() async {
    final pengontrolNamaKategori = TextEditingController();
    String ikonDipilih = 'lainnya';

    final berhasil = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, aturStateDialog) => AlertDialog(
          title: const Text('Tambah Kategori Baru'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: pengontrolNamaKategori,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Nama Kategori',
                  hintText: 'Misal: Elektronik / Kosmetik',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: ikonDipilih,
                decoration: const InputDecoration(labelText: 'Ikon Kategori'),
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
                    aturStateDialog(() => ikonDipilih = nilai);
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

    if (berhasil == true && pengontrolNamaKategori.text.trim().isNotEmpty) {
      if (!mounted) {
        return;
      }
      final layanan = context.read<LayananInventaris>();
      final idBaru = await layanan.tambahKategori(
        pengontrolNamaKategori.text.trim(),
        ikonDipilih,
      );
      setState(() {
        _kategoriTerpilihId = idBaru;
      });
    }
    pengontrolNamaKategori.dispose();
  }

  Future<void> _bukaKalkulatorHarga() async {
    final hasilKalkulator =
        await Navigator.of(context).push<HasilInputKalkulator>(
          buatRuteTransisiHalus(
            HalamanKalkulatorHpp(
              hargaBeliAwal: _hargaBeliAwal,
              hargaJualAwal: _hargaJual,
              daftarKomponenAwal: _daftarKomponenHpp,
            ),
          ),
        );

    if (hasilKalkulator != null && mounted) {
      setState(() {
        _hargaBeliAwal = hasilKalkulator.hargaBeliAwal;
        _hargaHpp = hasilKalkulator.hargaHpp;
        _hargaJual = hasilKalkulator.hargaJual;
        _daftarKomponenHpp = hasilKalkulator.daftarKomponen;
      });
    }
  }

  Future<void> _simpanProduk() async {
    if (!_kunciForm.currentState!.validate()) {
      return;
    }

    if (_hargaJual == null || _hargaJual! <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Silakan hitung harga produk melalui Kalkulator HPP terlebih dahulu.',
          ),
        ),
      );
      return;
    }

    final layanan = context.read<LayananInventaris>();
    final hargaBeli = _hargaBeliAwal ?? 0;
    final hargaHppFinal = _hargaHpp ?? hargaBeli;
    final hargaJual = _hargaJual!;

    setState(() => _sedangMenyimpan = true);

    try {
      final waktuSekarang = DateTime.now().toIso8601String();
      final produkData = ProdukModel(
        id: widget.produkEdit?.id,
        kategoriId: _kategoriTerpilihId,
        kodeSku: _pengontrolSku.text.trim(),
        namaProduk: _pengontrolNama.text.trim(),
        deskripsi: _pengontrolDeskripsi.text.trim(),
        satuan: _pengontrolSatuan.text.trim().isEmpty
            ? 'pcs'
            : _pengontrolSatuan.text.trim(),
        stokSaatIni: int.tryParse(_pengontrolStok.text.trim()) ?? 0,
        stokMinimum: int.tryParse(_pengontrolStokMinimum.text.trim()) ?? 5,
        hargaBeliAwal: hargaBeli,
        hargaHpp: hargaHppFinal,
        hargaJual: hargaJual,
        pathFoto: _pathFotoLokal,
        tampilDiKatalog: _tampilDiKatalog,
        dibuatPada: widget.produkEdit?.dibuatPada ?? waktuSekarang,
        diperbaruiPada: waktuSekarang,
      );

      final int idProdukDisimpan;
      if (_apakahModeEdit) {
        await layanan.perbaruiProduk(produkData);
        idProdukDisimpan = produkData.id!;
      } else {
        idProdukDisimpan = await layanan.tambahProduk(produkData);
      }

      if (_daftarKomponenHpp.isNotEmpty || _apakahModeEdit) {
        await layanan.simpanHasilKalkulatorKeProduk(
          produkId: idProdukDisimpan,
          daftarKomponen: _daftarKomponenHpp,
          hargaBeliAwal: hargaBeli,
          hargaHppBaru: hargaHppFinal,
          hargaJualBaru: hargaJual,
        );
      }

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (kesalahan) {
      setState(() => _sedangMenyimpan = false);
      if (mounted) {
        final pesan = kesalahan.toString().contains('UNIQUE')
            ? 'Kode SKU sudah terdaftar pada produk lain. Gunakan kode SKU berbeda.'
            : 'Gagal menyimpan produk: $kesalahan';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(pesan)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final daftarKategori = context.watch<LayananInventaris>().daftarKategori;
    // Pastikan kategori terpilih masih valid jika kategori sebelumnya dihapus
    final kategoriMasihAda = _kategoriTerpilihId != null &&
        daftarKategori.any((k) => k.id == _kategoriTerpilihId);
    final nilaiDropdownKategori = kategoriMasihAda ? _kategoriTerpilihId : null;

    final nilaiModal = _hargaBeliAwal ?? 0;
    final nilaiHpp = _hargaHpp ?? nilaiModal;
    final nilaiJual = _hargaJual ?? 0;
    final sudahAdaHarga = nilaiJual > 0;
    final estimasiLaba = nilaiJual - nilaiHpp;
    final estimasiMargin =
        nilaiJual > 0 ? (estimasiLaba / nilaiJual) * 100 : 0.0;

    final adaFoto = _pathFotoLokal != null &&
        _pathFotoLokal!.isNotEmpty &&
        File(_pathFotoLokal!).existsSync();
    final kodeSkuSaatIni = _pengontrolSku.text.trim();

    return Scaffold(
      appBar: AppBar(
        title: Text(_apakahModeEdit ? 'Edit Produk' : 'Tambah Produk Baru'),
      ),
      body: Form(
        key: _kunciForm,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // Pemilih dan editor foto lokal produk
            InkWell(
              onTap: _tampilkanPilihanSumberFoto,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 184,
                decoration: BoxDecoration(
                  color: TemaAplikasi.permukaanKartu,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: TemaAplikasi.garisBatas),
                ),
                child: adaFoto
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.file(File(_pathFotoLokal!), fit: BoxFit.cover),
                            Positioned(
                              right: 10,
                              bottom: 10,
                              child: Row(
                                children: [
                                  GestureDetector(
                                    onTap: () => _bukaEditorFoto(_pathFotoLokal!),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: TemaAplikasi.navyMerek
                                            .withValues(alpha: 0.88),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.crop_rotate,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Edit Foto',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.65),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'Ganti',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo_outlined,
                            size: 34,
                            color: TemaAplikasi.navyMerek,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Tambah & Edit Foto Produk (Opsional)',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: TemaAplikasi.teksUtama,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Bisa potong, putar, & simpan lokal 100% offline',
                            style: TextStyle(
                              fontSize: 12,
                              color: TemaAplikasi.teksRedup,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 16),

            // Input Kode SKU + tombol Scan Barcode Kamera
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _pengontrolSku,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Kode SKU / Barcode *',
                      hintText: 'Ketik, scan kemasan, atau buat QR otomatis',
                    ),
                    validator: (nilai) {
                      if (nilai == null || nilai.trim().isEmpty) {
                        return 'Kode SKU wajib diisi atau dibuat otomatis';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: _pindaiBarcodeKeSku,
                  tooltip: 'Scan Barcode / QR Kamera',
                  style: IconButton.styleFrom(
                    minimumSize: const Size(48, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.qr_code_scanner),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Tombol Generate Kode & QR Otomatis + Pratinjau QR Langsung
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: TemaAplikasi.permukaanKartu,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: TemaAplikasi.garisBatas),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'QR Code Produk (Offline)',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: TemaAplikasi.teksUtama,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Buat kode & gambar QR otomatis untuk ditempel di barang.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: TemaAplikasi.teksRedup,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () {
                          setState(() {
                            _pengontrolSku.text =
                                FormatRupiah.buatKodeSkuOtomatis();
                          });
                        },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        icon: const Icon(Icons.qr_code_2, size: 18),
                        label: const Text('Generate QR'),
                      ),
                    ],
                  ),
                  if (kodeSkuSaatIni.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        RepaintBoundary(
                          key: _kunciQr,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: TemaAplikasi.garisBatas),
                            ),
                            child: QrImageView(
                              data: kodeSkuSaatIni,
                              version: QrVersions.auto,
                              size: 92,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                kodeSkuSaatIni,
                                style: TemaAplikasi.gayaAngka(
                                  ukuran: 14,
                                  tebal: FontWeight.w700,
                                  warna: TemaAplikasi.navyMerek,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'QR aktif otomatis mengikuti kode SKU di atas.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: TemaAplikasi.teksRedup,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextButton.icon(
                                onPressed: _bagikanGambarQr,
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                ),
                                icon: const Icon(Icons.share_outlined, size: 16),
                                label: const Text('Bagikan / Simpan QR'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _pengontrolNama,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Nama Produk *',
                hintText: 'Masukkan nama barang',
              ),
              validator: (nilai) {
                if (nilai == null || nilai.trim().isEmpty) {
                  return 'Nama produk wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),

            // Dropdown Kategori (opsional) + tombol tambah kategori baru
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    initialValue: nilaiDropdownKategori,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Kategori / Filter (Opsional)',
                    ),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('Tanpa Kategori'),
                      ),
                      for (final kategori in daftarKategori)
                        DropdownMenuItem<int?>(
                          value: kategori.id,
                          child: Text(kategori.namaKategori),
                        ),
                    ],
                    onChanged: (nilai) {
                      setState(() => _kategoriTerpilihId = nilai);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  onPressed: _tambahKategoriBaru,
                  tooltip: 'Tambah Kategori Baru',
                  style: IconButton.styleFrom(
                    minimumSize: const Size(48, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _pengontrolDeskripsi,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Deskripsi Produk (tampil di Katalog)',
                hintText: 'Keterangan singkat ukuran, varian, atau bahan produk',
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _pengontrolStok,
                    keyboardType: TextInputType.number,
                    enabled: !_apakahModeEdit,
                    decoration: InputDecoration(
                      labelText:
                          _apakahModeEdit ? 'Stok Saat Ini' : 'Stok Awal *',
                      hintText: '0',
                      helperText: _apakahModeEdit
                          ? 'Ubah lewat mutasi stok'
                          : null,
                    ),
                    validator: (nilai) {
                      final angka = int.tryParse((nilai ?? '').trim());
                      if (angka == null || angka < 0) {
                        return 'Angka valid (>= 0)';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _pengontrolStokMinimum,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Stok Minimum',
                    ),
                    validator: (nilai) {
                      final angka = int.tryParse((nilai ?? '').trim());
                      if (angka == null || angka < 0) {
                        return 'Angka valid (>= 0)';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _pengontrolSatuan,
                    decoration: const InputDecoration(
                      labelText: 'Satuan',
                      hintText: 'pcs / box',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Bagian Harga & Margin Produk melalui Kalkulator HPP
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: TemaAplikasi.permukaanKartu,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: TemaAplikasi.garisBatas),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Harga & Margin Produk *',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: TemaAplikasi.teksUtama,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (!sudahAdaHarga) ...[
                    const Text(
                      'Hitung harga modal, biaya tambahan, dan persentase margin lewat Kalkulator HPP untuk mengisi harga jual otomatis.',
                      style: TextStyle(
                        fontSize: 13,
                        color: TemaAplikasi.teksRedup,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: _bukaKalkulatorHarga,
                      icon: const Icon(Icons.calculate_outlined),
                      label: const Text('Hitung Harga di Kalkulator HPP'),
                    ),
                  ] else ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Harga Jual ke Pelanggan',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: TemaAplikasi.teksSekunder,
                          ),
                        ),
                        Text(
                          FormatRupiah.formatNominal(nilaiJual),
                          style: TemaAplikasi.gayaAngka(
                            ukuran: 18,
                            tebal: FontWeight.w800,
                            warna: TemaAplikasi.navyMerek,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Modal Awal / Total HPP',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: TemaAplikasi.teksRedup,
                          ),
                        ),
                        Text(
                          '${FormatRupiah.formatNominal(nilaiModal)} / ${FormatRupiah.formatNominal(nilaiHpp)}',
                          style: TemaAplikasi.gayaAngka(
                            ukuran: 13,
                            tebal: FontWeight.w600,
                            warna: TemaAplikasi.teksSekunder,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: estimasiLaba >= 0
                            ? TemaAplikasi.hijauLembut
                            : TemaAplikasi.merahLembut,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Estimasi Laba / Unit',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: estimasiLaba >= 0
                                  ? TemaAplikasi.primerHijau
                                  : TemaAplikasi.bahayaMerah,
                            ),
                          ),
                          Text(
                            '${FormatRupiah.formatNominal(estimasiLaba)} (${FormatRupiah.formatPersen(estimasiMargin)})',
                            style: TemaAplikasi.gayaAngka(
                              ukuran: 13.5,
                              tebal: FontWeight.w800,
                              warna: estimasiLaba >= 0
                                  ? TemaAplikasi.primerHijau
                                  : TemaAplikasi.bahayaMerah,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _bukaKalkulatorHarga,
                      icon: const Icon(Icons.calculate_outlined),
                      label: const Text('Hitung Ulang di Kalkulator'),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            SwitchListTile(
              value: _tampilDiKatalog,
              onChanged: (nilai) => setState(() => _tampilDiKatalog = nilai),
              title: const Text(
                'Tampilkan di Katalog Pelanggan',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
              ),
              subtitle: const Text(
                'Jika aktif, produk dapat dilihat pelanggan pada tab Katalog',
                style: TextStyle(fontSize: 12.5),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            const SizedBox(height: 20),

            FilledButton.icon(
              onPressed: _sedangMenyimpan ? null : _simpanProduk,
              icon: _sedangMenyimpan
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                _apakahModeEdit ? 'Simpan Perubahan' : 'Simpan Produk Baru',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
