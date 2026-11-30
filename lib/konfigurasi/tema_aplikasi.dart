import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Konfigurasi palet warna, tipografi, dan tema visual aplikasi MyStockVIP.
class TemaAplikasi {
  TemaAplikasi._();

  /// Dapat dimatikan saat pengujian offline agar tidak memicu unduhan Google Fonts.
  static bool gunakanGoogleFonts = true;

  // Palet warna Warm Organic & Editorial (kontras tinggi & ramah mata)
  static const Color latarUtama = Color(0xFFFAF8F5);
  static const Color permukaanKartu = Color(0xFFFFFFFF);
  static const Color permukaanSekunder = Color(0xFFF3EFEA);
  static const Color garisBatas = Color(0xFFE7E5E4);

  // Warna identitas merek (Navy & Gold dari logo resmi MyStockVIP) & status
  static const Color navyMerek = Color(0xFF0F2A4A);
  static const Color navyLembut = Color(0xFFE7EEF6);
  static const Color emasVip = Color(0xFFF5B800);
  static const Color emasTeks = Color(0xFF9A5B00);
  static const Color teksSubjudulMerek = Color(0xFF4A5B73);

  static const Color primerHijau = Color(0xFF1B4332);
  static const Color hijauLembut = Color(0xFFE8F2ED);
  static const Color aksenTerakota = Color(0xFFC2410C);
  static const Color terakotaLembut = Color(0xFFFCEEE8);
  static const Color peringatanAmber = Color(0xFFD97706);
  static const Color amberLembut = Color(0xFFFEF3C7);
  static const Color bahayaMerah = Color(0xFFB91C1C);
  static const Color merahLembut = Color(0xFFFEE2E2);

  // Hierarki warna teks
  static const Color teksUtama = Color(0xFF1C1917);
  static const Color teksSekunder = Color(0xFF44403C);
  static const Color teksRedup = Color(0xFF78716C);

  /// Menghasilkan gaya teks dasar sesuai pengaturan font aktif.
  static TextStyle _gayaTeks({
    double? ukuran,
    FontWeight? tebal,
    Color? warna,
    double? jarakHuruf,
    List<FontFeature>? fiturFont,
  }) {
    if (gunakanGoogleFonts) {
      return GoogleFonts.plusJakartaSans(
        fontSize: ukuran,
        fontWeight: tebal,
        color: warna,
        letterSpacing: jarakHuruf,
        fontFeatures: fiturFont,
      );
    }
    return TextStyle(
      fontFamily: 'Roboto',
      fontSize: ukuran,
      fontWeight: tebal,
      color: warna,
      letterSpacing: jarakHuruf,
      fontFeatures: fiturFont,
    );
  }

  /// Membuat gaya teks angka dengan lebar sejajar (tabular figures) untuk harga & stok.
  static TextStyle gayaAngka({
    double ukuran = 15,
    FontWeight tebal = FontWeight.w700,
    Color warna = teksUtama,
  }) {
    return _gayaTeks(
      ukuran: ukuran,
      tebal: tebal,
      warna: warna,
      fiturFont: const [FontFeature.tabularFigures()],
    );
  }

  /// Menghasilkan konfigurasi ThemeData utama aplikasi (mode terang).
  static ThemeData buatTemaTerang() {
    final skemaWarna = ColorScheme.fromSeed(
      seedColor: navyMerek,
      primary: navyMerek,
      secondary: emasTeks,
      surface: permukaanKartu,
      error: bahayaMerah,
    );

    final teksDasar =
        (gunakanGoogleFonts
                ? GoogleFonts.plusJakartaSansTextTheme()
                : ThemeData.light().textTheme.apply(fontFamily: 'Roboto'))
            .apply(
              bodyColor: teksSekunder,
              displayColor: teksUtama,
            );

    return ThemeData(
      useMaterial3: true,
      fontFamily: gunakanGoogleFonts ? null : 'Roboto',
      colorScheme: skemaWarna,
      scaffoldBackgroundColor: latarUtama,
      textTheme: teksDasar,
      appBarTheme: AppBarTheme(
        backgroundColor: latarUtama,
        foregroundColor: teksUtama,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: _gayaTeks(
          ukuran: 20,
          tebal: FontWeight.w700,
          warna: teksUtama,
          jarakHuruf: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: permukaanKartu,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: garisBatas, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: permukaanKartu,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: garisBatas),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: garisBatas),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: navyMerek, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: bahayaMerah),
        ),
        labelStyle: const TextStyle(color: teksRedup, fontSize: 14),
        hintStyle: const TextStyle(color: teksRedup, fontSize: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: navyMerek,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: _gayaTeks(
            ukuran: 14,
            tebal: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: navyMerek,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: const BorderSide(color: navyMerek, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: _gayaTeks(
            ukuran: 14,
            tebal: FontWeight.w600,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: permukaanKartu,
        indicatorColor: navyLembut,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final terpilih = states.contains(WidgetState.selected);
          return _gayaTeks(
            ukuran: 12,
            tebal: terpilih ? FontWeight.w700 : FontWeight.w500,
            warna: terpilih ? navyMerek : teksRedup,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final terpilih = states.contains(WidgetState.selected);
          return IconThemeData(
            color: terpilih ? navyMerek : teksRedup,
            size: 24,
          );
        }),
      ),
      dividerTheme: const DividerThemeData(
        color: garisBatas,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
