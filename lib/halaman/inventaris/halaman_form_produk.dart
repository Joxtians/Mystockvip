import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as jalur;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../konfigurasi/format_rupiah.dart';
import '../../konfigurasi/tema_aplikasi.dart';
import '../../konfigurasi/transisi_halaman.dart';
import '../../layanan/layanan_inventaris.dart';
import '../../model/produk_model.dart';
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
  final _pemilihGambar = ImagePicker();

  late TextEditingController _pengontrolSku;
  late TextEditingController _pengontrolNama;
  late TextEditingController _pengontrolDeskripsi;
  late TextEditingController _pengontrolSatuan;
  late TextEditingController _pengontrolStok;
  late TextEditingController _pengontrolStokMinimum;
  late TextEditingController _pengontrolHargaBeli;
  late TextEditingController _pengontrolHargaHpp;
  late TextEditingController _pengontrolHargaJual;

  int? _kategoriTerpilihId;
  String? _pathFotoLokal;
  bool _tampilDiKatalog = true;
  bool _sedangMenyimpan = false;

  bool get _apakahModeEdit => widget.produkEdit != null;

  @override
  void initState() {
    super.initState();
    final produk = widget.produkEdit;
    _pengontrolSku = TextEditingController(
      text: produk?.kodeSku ?? widget.skuAwal ?? FormatRupiah.buatKodeSkuOtomatis(),
    );
    _pengontrolNama = TextEditingController(text: produk?.namaProduk ?? '');
    _pengontrolDeskripsi = TextEditingController(text: produk?.deskripsi ?? '');
    _pengontrolSatuan = TextEditingController(text: produk?.satuan ?? 'pcs');
    _pengontrolStok = TextEditingController(
      text: (produk?.stokSaatIni ?? 0).toString(),
    );
    _pengontrolStokMinimum = TextEditingController(
      text: (produk?.stokMinimum ?? 5).toString(),
    );
    _pengontrolHargaBeli = TextEditingController(
      text: produk != null ? produk.hargaBeliAwal.toStringAsFixed(0) : '',
    );
    _pengontrolHargaHpp = TextEditingController(
      text: produk != null ? produk.hargaHpp.toStringAsFixed(0) : '',
    );
    _pengontrolHargaJual = TextEditingController(
      text: produk != null ? produk.hargaJual.toStringAsFixed(0) : '',
    );

    _pathFotoLokal = produk?.pathFoto;
    _tampilDiKatalog = produk?.tampilDiKatalog ?? true;
    _kategoriTerpilihId = produk?.kategoriId;
  }

  @override
  void dispose() {
    _pengontrolSku.dispose();
    _pengontrolNama.dispose();
    _pengontrolDeskripsi.dispose();
    _pengontrolSatuan.dispose();
    _pengontrolStok.dispose();
    _pengontrolStokMinimum.dispose();
    _pengontrolHargaBeli.dispose();
    _pengontrolHargaHpp.dispose();
    _pengontrolHargaJual.dispose();
    super.dispose();
  }

  Future<void> _pilihFotoProduk(ImageSource sumber) async {
    try {
      // Kompres gambar langsung agar ukuran file kecil (~100-200 KB) dan tidak membebani penyimpanan
      final berkasDipilih = await _pemilihGambar.pickImage(
        source: sumber,
        maxWidth: 800,
        imageQuality: 80,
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

      setState(() {
        _pathFotoLokal = berkasTersimpan.path;
      });
    } catch (kesalahan) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengambil foto: $kesalahan')),
        );
      }
    }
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
          judulHalaman: 'Scan Barcode untuk SKU',
        ),
      ),
    );

    if (hasilScan != null && hasilScan.isNotEmpty) {
      setState(() {
        _pengontrolSku.text = hasilScan;
      });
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
  }

  Future<void> _simpanProduk() async {
    if (!_kunciForm.currentState!.validate()) {
      return;
    }

    final layanan = context.read<LayananInventaris>();
    final kategoriId = _kategoriTerpilihId ??
        (layanan.daftarKategori.isNotEmpty
            ? layanan.daftarKategori.first.id!
            : 1);

    final hargaBeli = double.tryParse(_pengontrolHargaBeli.text.trim()) ?? 0;
    final hargaHppInput = double.tryParse(_pengontrolHargaHpp.text.trim());
    // Jika HPP dikosongkan, gunakan harga beli awal sebagai HPP dasar
    final hargaHppFinal = hargaHppInput ?? hargaBeli;
    final hargaJual = double.tryParse(_pengontrolHargaJual.text.trim()) ?? 0;

    setState(() => _sedangMenyimpan = true);

    try {
      final waktuSekarang = DateTime.now().toIso8601String();
      final produkData = ProdukModel(
        id: widget.produkEdit?.id,
        kategoriId: kategoriId,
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

      if (_apakahModeEdit) {
        await layanan.perbaruiProduk(produkData);
      } else {
        await layanan.tambahProduk(produkData);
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
    final kategoriAktifId = _kategoriTerpilihId ??
        (daftarKategori.isNotEmpty ? daftarKategori.first.id : null);

    final nilaiHpp = double.tryParse(_pengontrolHargaHpp.text.trim()) ??
        (double.tryParse(_pengontrolHargaBeli.text.trim()) ?? 0);
    final nilaiJual = double.tryParse(_pengontrolHargaJual.text.trim()) ?? 0;
    final estimasiLaba = nilaiJual - nilaiHpp;
    final estimasiMargin =
        nilaiJual > 0 ? (estimasiLaba / nilaiJual) * 100 : 0.0;

    final adaFoto = _pathFotoLokal != null &&
        _pathFotoLokal!.isNotEmpty &&
        File(_pathFotoLokal!).existsSync();

    return Scaffold(
      appBar: AppBar(
        title: Text(_apakahModeEdit ? 'Edit Produk' : 'Tambah Produk Baru'),
      ),
      body: Form(
        key: _kunciForm,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // Pemilih foto lokal produk
            InkWell(
              onTap: _tampilkanPilihanSumberFoto,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 168,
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
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'Ubah Foto',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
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
                            color: TemaAplikasi.primerHijau,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Tambah Foto Produk (Opsional)',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: TemaAplikasi.teksUtama,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Disimpan lokal & dikompres otomatis agar ringan',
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

            // Input Kode SKU dengan tombol Scan Barcode & Buat Otomatis
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _pengontrolSku,
                    decoration: const InputDecoration(
                      labelText: 'Kode SKU / Barcode *',
                      hintText: 'Contoh: VIP-001 atau scan kemasan',
                    ),
                    validator: (nilai) {
                      if (nilai == null || nilai.trim().isEmpty) {
                        return 'Kode SKU wajib diisi';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: _pindaiBarcodeKeSku,
                  tooltip: 'Scan Barcode Kamera',
                  style: IconButton.styleFrom(
                    minimumSize: const Size(48, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.qr_code_scanner),
                ),
                const SizedBox(width: 6),
                IconButton.outlined(
                  onPressed: () {
                    setState(() {
                      _pengontrolSku.text = FormatRupiah.buatKodeSkuOtomatis();
                    });
                  },
                  tooltip: 'Buat SKU Otomatis',
                  style: IconButton.styleFrom(
                    minimumSize: const Size(48, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.auto_awesome_outlined),
                ),
              ],
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _pengontrolNama,
              decoration: const InputDecoration(
                labelText: 'Nama Produk *',
                hintText: 'Misal: Kopi Arabika Gayo 250g',
              ),
              validator: (nilai) {
                if (nilai == null || nilai.trim().isEmpty) {
                  return 'Nama produk wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),

            // Dropdown Kategori + tombol tambah kategori baru
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: kategoriAktifId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kategori *'),
                    items: daftarKategori
                        .map(
                          (kategori) => DropdownMenuItem<int>(
                            value: kategori.id,
                            child: Text(kategori.namaKategori),
                          ),
                        )
                        .toList(),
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
                hintText: 'Keterangan singkat ukuran, rasa, atau bahan produk',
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
                      helperText: _apakahModeEdit
                          ? 'Ubah lewat menu mutasi stok'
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
                      labelText: 'Batas Stok Minimum',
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

            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _pengontrolHargaBeli,
                    keyboardType: TextInputType.number,
                    onChanged: (nilai) {
                      // Isi otomatis HPP jika sebelumnya masih kosong pada mode tambah
                      if (!_apakahModeEdit &&
                          _pengontrolHargaHpp.text.trim().isEmpty) {
                        setState(() {});
                      } else {
                        setState(() {});
                      }
                    },
                    decoration: const InputDecoration(
                      labelText: 'Harga Modal / Beli *',
                      prefixText: 'Rp ',
                    ),
                    validator: (nilai) {
                      final angka = double.tryParse((nilai ?? '').trim());
                      if (angka == null || angka < 0) {
                        return 'Isi nominal valid';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _pengontrolHargaHpp,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Total HPP (Opsional)',
                      prefixText: 'Rp ',
                      helperText: 'Kosongkan = modal awal',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _pengontrolHargaJual,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Harga Jual ke Pelanggan *',
                prefixText: 'Rp ',
              ),
              validator: (nilai) {
                final angka = double.tryParse((nilai ?? '').trim());
                if (angka == null || angka <= 0) {
                  return 'Harga jual harus lebih dari 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),

            // Pratinjau margin langsung saat mengisi harga
            Container(
              padding: const EdgeInsets.all(14),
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
                      ukuran: 14,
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
