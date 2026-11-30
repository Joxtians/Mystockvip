import '../model/komponen_hpp_model.dart';

/// Objek hasil perhitungan rincian HPP, rekomendasi harga jual, dan laba.
class HasilKalkulasiHpp {
  final double hargaBeliAwal;
  final double totalBiayaTambahan;
  final double totalHpp;
  final double hargaJual;
  final double labaPerUnit;
  final double persenMargin;
  final double persenMarkup;

  const HasilKalkulasiHpp({
    required this.hargaBeliAwal,
    required this.totalBiayaTambahan,
    required this.totalHpp,
    required this.hargaJual,
    required this.labaPerUnit,
    required this.persenMargin,
    required this.persenMarkup,
  });
}

/// Layanan murni untuk menghitung Harga Pokok Penjualan (HPP), margin, dan markup produk.
class LayananKalkulatorHpp {
  LayananKalkulatorHpp._();

  /// Menjumlahkan seluruh nominal komponen biaya tambahan.
  static double hitungTotalBiayaTambahan(List<KomponenHppModel> daftarBiaya) {
    double total = 0;
    for (final biaya in daftarBiaya) {
      if (biaya.nominal > 0) {
        total += biaya.nominal;
      }
    }
    return total;
  }

  /// Menghitung rekomendasi harga jual agar memperoleh target margin keuntungan tertentu.
  static double hitungRekomendasiHargaJual({
    required double totalHpp,
    required double targetMarginPersen,
  }) {
    if (totalHpp <= 0) {
      return 0;
    }

    // Batasi margin antara 0% sampai 95% agar tidak terjadi pembagian dengan nol
    final marginAman = targetMarginPersen.clamp(0.0, 95.0);
    if (marginAman == 0) {
      return totalHpp;
    }

    final pembagi = 1 - (marginAman / 100);
    return (totalHpp / pembagi).ceilToDouble();
  }

  /// Menghitung seluruh metrik laba berdasarkan harga jual yang ditentukan manual.
  static HasilKalkulasiHpp hitungDariHargaJual({
    required double hargaBeliAwal,
    required List<KomponenHppModel> daftarBiaya,
    required double hargaJual,
  }) {
    final modalAwalAman = hargaBeliAwal < 0 ? 0.0 : hargaBeliAwal;
    final totalBiayaTambahan = hitungTotalBiayaTambahan(daftarBiaya);
    final totalHpp = modalAwalAman + totalBiayaTambahan;
    final hargaJualAman = hargaJual < 0 ? 0.0 : hargaJual;
    final labaPerUnit = hargaJualAman - totalHpp;

    double persenMargin = 0;
    if (hargaJualAman > 0) {
      persenMargin = (labaPerUnit / hargaJualAman) * 100;
    }

    double persenMarkup = 0;
    if (totalHpp > 0) {
      persenMarkup = (labaPerUnit / totalHpp) * 100;
    }

    return HasilKalkulasiHpp(
      hargaBeliAwal: modalAwalAman,
      totalBiayaTambahan: totalBiayaTambahan,
      totalHpp: totalHpp,
      hargaJual: hargaJualAman,
      labaPerUnit: labaPerUnit,
      persenMargin: persenMargin,
      persenMarkup: persenMarkup,
    );
  }

  /// Menghitung harga jual dan metrik laba berdasarkan persentase target margin.
  static HasilKalkulasiHpp hitungDariTargetMargin({
    required double hargaBeliAwal,
    required List<KomponenHppModel> daftarBiaya,
    required double targetMarginPersen,
  }) {
    final modalAwalAman = hargaBeliAwal < 0 ? 0.0 : hargaBeliAwal;
    final totalBiayaTambahan = hitungTotalBiayaTambahan(daftarBiaya);
    final totalHpp = modalAwalAman + totalBiayaTambahan;

    final hargaJualRekomendasi = hitungRekomendasiHargaJual(
      totalHpp: totalHpp,
      targetMarginPersen: targetMarginPersen,
    );

    return hitungDariHargaJual(
      hargaBeliAwal: modalAwalAman,
      daftarBiaya: daftarBiaya,
      hargaJual: hargaJualRekomendasi,
    );
  }
}
