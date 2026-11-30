import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as jalur;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../konfigurasi/format_rupiah.dart';
import '../model/produk_model.dart';
import '../model/riwayat_stok_model.dart';

/// Layanan untuk membuat laporan CSV (Excel/Sheets) dan membagikan info katalog ke pelanggan.
class LayananEksporCsv {
  LayananEksporCsv._();

  /// Mengamankan nilai teks agar sesuai aturan CSV RFC 4180 (mengapit tanda kutip jika ada koma).
  static String _amankanSelCsv(String nilai) {
    final bersih = nilai.replaceAll('\r\n', ' ').replaceAll('\n', ' ');
    if (bersih.contains(',') || bersih.contains('"')) {
      final kutipGanda = bersih.replaceAll('"', '""');
      return '"$kutipGanda"';
    }
    return bersih;
  }

  /// Menyusun isi teks CSV daftar inventaris produk beserta HPP, harga jual, dan nilai aset.
  static String buatTeksCsvInventaris(List<ProdukModel> daftarProduk) {
    final buffer = StringBuffer();
    buffer.writeln(
      'SKU,Nama Produk,Kategori,Satuan,Stok Saat Ini,Stok Minimum,Harga Beli Awal,HPP,Harga Jual,Laba Per Unit,Margin (%),Total Nilai Aset',
    );

    for (final produk in daftarProduk) {
      final baris = [
        _amankanSelCsv(produk.kodeSku),
        _amankanSelCsv(produk.namaProduk),
        _amankanSelCsv(produk.namaKategori ?? '-'),
        _amankanSelCsv(produk.satuan),
        produk.stokSaatIni.toString(),
        produk.stokMinimum.toString(),
        produk.hargaBeliAwal.toStringAsFixed(0),
        produk.hargaHpp.toStringAsFixed(0),
        produk.hargaJual.toStringAsFixed(0),
        produk.labaPerUnit.toStringAsFixed(0),
        produk.persenMargin.toStringAsFixed(1),
        produk.totalNilaiAsetStok.toStringAsFixed(0),
      ].join(',');
      buffer.writeln(baris);
    }

    return buffer.toString();
  }

  /// Menyusun isi teks CSV riwayat mutasi stok dan estimasi laba.
  static String buatTeksCsvRiwayat(List<RiwayatStokModel> daftarRiwayat) {
    final buffer = StringBuffer();
    buffer.writeln(
      'Tanggal,SKU,Nama Produk,Jenis Transaksi,Jumlah,Harga Jual Saat Itu,HPP Saat Itu,Total Nilai,Estimasi Laba,Catatan',
    );

    for (final item in daftarRiwayat) {
      final baris = [
        _amankanSelCsv(
          FormatRupiah.formatTanggalIndonesia(item.tanggalTransaksi),
        ),
        _amankanSelCsv(item.kodeSku ?? '-'),
        _amankanSelCsv(item.namaProduk ?? '-'),
        _amankanSelCsv(item.jenisTransaksi),
        item.jumlah.toString(),
        item.hargaSatuanSaatItu.toStringAsFixed(0),
        item.hppSaatItu.toStringAsFixed(0),
        item.totalNilai.toStringAsFixed(0),
        item.estimasiLaba.toStringAsFixed(0),
        _amankanSelCsv(item.catatan),
      ].join(',');
      buffer.writeln(baris);
    }

    return buffer.toString();
  }

  /// Menyimpan teks CSV ke file sementara lalu memicu dialog bagikan sistem (WhatsApp/Drive/Email).
  static Future<void> eksporDanBagikanInventaris(
    List<ProdukModel> daftarProduk,
  ) async {
    final isiCsv = buatTeksCsvInventaris(daftarProduk);
    await _simpanDanBagikanCsv(
      isiCsv: isiCsv,
      awalanNamaFile: 'laporan_inventaris_mystockvip',
      subjek: 'Laporan Inventaris MyStockVIP',
    );
  }

  /// Mengekspor riwayat mutasi stok & laba ke file CSV.
  static Future<void> eksporDanBagikanRiwayat(
    List<RiwayatStokModel> daftarRiwayat,
  ) async {
    final isiCsv = buatTeksCsvRiwayat(daftarRiwayat);
    await _simpanDanBagikanCsv(
      isiCsv: isiCsv,
      awalanNamaFile: 'laporan_mutasi_laba_mystockvip',
      subjek: 'Laporan Mutasi Stok & Laba MyStockVIP',
    );
  }

  static Future<void> _simpanDanBagikanCsv({
    required String isiCsv,
    required String awalanNamaFile,
    required String subjek,
  }) async {
    final direktoriSementara = await getTemporaryDirectory();
    final capWaktu = DateTime.now().millisecondsSinceEpoch;
    final lokasiFile = jalur.join(
      direktoriSementara.path,
      '${awalanNamaFile}_$capWaktu.csv',
    );

    final fileCsv = File(lokasiFile);
    await fileCsv.writeAsString(isiCsv);

    await Share.shareXFiles(
      [XFile(fileCsv.path, mimeType: 'text/csv')],
      subject: subjek,
    );
  }

  /// Menyusun teks katalog produk untuk pelanggan (tanpa menampilkan modal/HPP).
  static String buatTeksKatalogProduk(ProdukModel produk) {
    final statusStok = produk.apakahStokHabis
        ? 'Stok Habis'
        : 'Tersedia (${produk.stokSaatIni} ${produk.satuan})';

    final buffer = StringBuffer();
    buffer.writeln('*${produk.namaProduk}*');
    buffer.writeln('Harga: ${FormatRupiah.formatNominal(produk.hargaJual)} / ${produk.satuan}');
    buffer.writeln('Status: $statusStok');
    if (produk.deskripsi.trim().isNotEmpty) {
      buffer.writeln('');
      buffer.writeln(produk.deskripsi.trim());
    }
    buffer.writeln('');
    buffer.write('Kode Produk: ${produk.kodeSku}');
    return buffer.toString();
  }

  /// Membagikan informasi produk katalog (plus foto jika ada) ke WhatsApp atau aplikasi lain.
  static Future<void> bagikanInfoProdukKatalog(ProdukModel produk) async {
    final teksKatalog = buatTeksKatalogProduk(produk);
    final pathFoto = produk.pathFoto;

    if (pathFoto != null && pathFoto.isNotEmpty && File(pathFoto).existsSync()) {
      await Share.shareXFiles(
        [XFile(pathFoto)],
        text: teksKatalog,
        subject: produk.namaProduk,
      );
      return;
    }

    await Share.share(teksKatalog, subject: produk.namaProduk);
  }

  /// Mengubah tampilan widget QR menjadi gambar PNG lalu membagikannya untuk dicetak/ditempel.
  static Future<void> bagikanGambarWidgetQr({
    required GlobalKey kunciWidgetQr,
    required String kodeSku,
    required String namaProduk,
  }) async {
    final objekRender = kunciWidgetQr.currentContext?.findRenderObject();
    if (objekRender is! RenderRepaintBoundary) {
      throw Exception('Gambar QR belum siap dibagikan.');
    }

    final gambar = await objekRender.toImage(pixelRatio: 3.0);
    final dataByte = await gambar.toByteData(format: ui.ImageByteFormat.png);
    if (dataByte == null) {
      throw Exception('Gagal membuat file gambar QR.');
    }

    final direktoriSementara = await getTemporaryDirectory();
    final namaBersih = kodeSku.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final lokasiFile = jalur.join(
      direktoriSementara.path,
      'qr_${namaBersih}_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    await File(lokasiFile).writeAsBytes(dataByte.buffer.asUint8List());

    final labelProduk = namaProduk.trim().isEmpty ? 'Produk Baru' : namaProduk.trim();
    await Share.shareXFiles(
      [XFile(lokasiFile, mimeType: 'image/png')],
      text: 'Stiker QR SKU: $kodeSku ($labelProduk)',
      subject: 'QR Code SKU $kodeSku',
    );
  }
}
