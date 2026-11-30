import 'dart:math';

/// Kumpulan fungsi bantu pemformatan mata uang, persentase, tanggal, dan kode SKU.
class FormatRupiah {
  FormatRupiah._();

  static const List<String> _daftarBulan = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// Memformat angka menjadi teks Rupiah rapi tanpa desimal (contoh: Rp 25.000).
  static String formatNominal(num nilai) {
    final apakahNegatif = nilai < 0;
    final angkaBulat = nilai.abs().round().toString();
    final buffer = StringBuffer();

    for (int i = 0; i < angkaBulat.length; i++) {
      final posisiDariKanan = angkaBulat.length - i;
      buffer.write(angkaBulat[i]);
      if (posisiDariKanan > 1 && posisiDariKanan % 3 == 1) {
        buffer.write('.');
      }
    }

    if (apakahNegatif) {
      return '-Rp ${buffer.toString()}';
    }
    return 'Rp ${buffer.toString()}';
  }

  /// Memformat nilai persentase dengan 1 angka di belakang koma (contoh: 32,5%).
  static String formatPersen(double nilai) {
    final teks = nilai.toStringAsFixed(1).replaceAll('.', ',');
    return '$teks%';
  }

  /// Memformat tanggal ISO-8601 ke format Indonesia yang mudah dibaca.
  static String formatTanggalIndonesia(String isoTanggal) {
    final tanggal = DateTime.tryParse(isoTanggal);
    if (tanggal == null) {
      return isoTanggal;
    }

    final tanggalLokal = tanggal.toLocal();
    final namaBulan = _daftarBulan[tanggalLokal.month - 1];
    final jam = tanggalLokal.hour.toString().padLeft(2, '0');
    final menit = tanggalLokal.minute.toString().padLeft(2, '0');
    return '${tanggalLokal.day} $namaBulan ${tanggalLokal.year}, $jam:$menit';
  }

  /// Menghasilkan kode SKU internal otomatis untuk produk UMKM tanpa barcode kemasan.
  static String buatKodeSkuOtomatis() {
    final sekarang = DateTime.now();
    final tahun = (sekarang.year % 100).toString().padLeft(2, '0');
    final bulan = sekarang.month.toString().padLeft(2, '0');
    final hari = sekarang.day.toString().padLeft(2, '0');
    final acak = (1000 + Random().nextInt(9000)).toString();
    return 'VIP-$tahun$bulan$hari-$acak';
  }
}
