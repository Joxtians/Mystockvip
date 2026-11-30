import 'package:flutter_test/flutter_test.dart';
import 'package:project_akhir_semester/konfigurasi/format_rupiah.dart';
import 'package:project_akhir_semester/layanan/layanan_ekspor_csv.dart';
import 'package:project_akhir_semester/layanan/layanan_kalkulator_hpp.dart';
import 'package:project_akhir_semester/model/komponen_hpp_model.dart';
import 'package:project_akhir_semester/model/produk_model.dart';

void main() {
  group('Pengujian LayananKalkulatorHpp', () {
    final daftarBiaya = [
      const KomponenHppModel(
        produkId: 1,
        namaBiaya: 'Kemasan Box',
        jenisBiaya: 'VARIABEL',
        nominal: 3000,
        dibuatPada: '2026-11-30T10:00:00',
      ),
      const KomponenHppModel(
        produkId: 1,
        namaBiaya: 'Stiker & Ongkir Bahan',
        jenisBiaya: 'VARIABEL',
        nominal: 2000,
        dibuatPada: '2026-11-30T10:00:00',
      ),
    ];

    test('menghitung total HPP, laba, margin, dan markup dari harga jual', () {
      final hasil = LayananKalkulatorHpp.hitungDariHargaJual(
        hargaBeliAwal: 20000,
        daftarBiaya: daftarBiaya,
        hargaJual: 50000,
      );

      expect(hasil.totalBiayaTambahan, 5000);
      expect(hasil.totalHpp, 25000);
      expect(hasil.labaPerUnit, 25000);
      expect(hasil.persenMargin, closeTo(50.0, 0.01));
      expect(hasil.persenMarkup, closeTo(100.0, 0.01));
    });

    test('menghitung rekomendasi harga jual dari target margin 25%', () {
      final hasil = LayananKalkulatorHpp.hitungDariTargetMargin(
        hargaBeliAwal: 25000,
        daftarBiaya: daftarBiaya,
        targetMarginPersen: 25,
      );

      // Total HPP = 30.000 -> Harga jual = 30.000 / 0.75 = 40.000
      expect(hasil.totalHpp, 30000);
      expect(hasil.hargaJual, 40000);
      expect(hasil.labaPerUnit, 10000);
      expect(hasil.persenMargin, closeTo(25.0, 0.01));
    });

    test('menangani kasus batas HPP 0 dan margin di atas 95%', () {
      expect(
        LayananKalkulatorHpp.hitungRekomendasiHargaJual(
          totalHpp: 0,
          targetMarginPersen: 30,
        ),
        0,
      );

      final hargaTerkunci = LayananKalkulatorHpp.hitungRekomendasiHargaJual(
        totalHpp: 10000,
        targetMarginPersen: 120,
      );
      // Margin dibatasi maksimal 95% -> 10.000 / 0.05 = 200.000
      expect(hargaTerkunci, 200000);
    });
  });

  group('Pengujian FormatRupiah dan Ekspor CSV', () {
    test('memformat nominal Rupiah positif dan negatif dengan benar', () {
      expect(FormatRupiah.formatNominal(25000), 'Rp 25.000');
      expect(FormatRupiah.formatNominal(-5000), '-Rp 5.000');
      expect(FormatRupiah.formatPersen(32.54), '32,5%');
    });

    test('mengamankan tanda koma pada ekspor CSV dan menyembunyikan HPP di teks katalog', () {
      final produk = const ProdukModel(
        id: 1,
        kategoriId: 1,
        namaKategori: 'Makanan',
        kodeSku: 'VIP-01',
        namaProduk: 'Kopi Gayo, Sangrai Medium',
        deskripsi: 'Kemasan 250g',
        satuan: 'pcs',
        stokSaatIni: 10,
        stokMinimum: 3,
        hargaBeliAwal: 30000,
        hargaHpp: 35000,
        hargaJual: 55000,
        tampilDiKatalog: true,
        dibuatPada: '2026-11-30T10:00:00',
        diperbaruiPada: '2026-11-30T10:00:00',
      );

      final csv = LayananEksporCsv.buatTeksCsvInventaris([produk]);
      expect(csv, contains('"Kopi Gayo, Sangrai Medium"'));
      expect(csv, contains('35000'));

      final teksKatalog = LayananEksporCsv.buatTeksKatalogProduk(produk);
      expect(teksKatalog, contains('Rp 55.000'));
      expect(teksKatalog, isNot(contains('35.000')));
      expect(teksKatalog, isNot(contains('30.000')));
    });
  });
}
