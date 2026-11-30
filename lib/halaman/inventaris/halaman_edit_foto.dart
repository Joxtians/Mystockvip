import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path/path.dart' as jalur;
import 'package:path_provider/path_provider.dart';

import '../../konfigurasi/tema_aplikasi.dart';

/// Halaman editor foto produk 100% offline untuk atur rasio potong, geser/zoom, putar, dan balik.
class HalamanEditFoto extends StatefulWidget {
  final String pathFotoAsli;

  const HalamanEditFoto({
    super.key,
    required this.pathFotoAsli,
  });

  @override
  State<HalamanEditFoto> createState() => _HalamanEditFotoState();
}

class _HalamanEditFotoState extends State<HalamanEditFoto> {
  final GlobalKey _kunciKanvas = GlobalKey();
  final TransformationController _pengontrolTransformasi =
      TransformationController();

  double _rasioBingkai = 1.0;
  int _jumlahPutar90 = 0;
  bool _balikHorizontal = false;
  bool _sedangMenyimpan = false;

  @override
  void dispose() {
    _pengontrolTransformasi.dispose();
    super.dispose();
  }

  void _putarFoto(int arah) {
    setState(() {
      _jumlahPutar90 = (_jumlahPutar90 + arah) % 4;
    });
  }

  void _resetEditan() {
    setState(() {
      _rasioBingkai = 1.0;
      _jumlahPutar90 = 0;
      _balikHorizontal = false;
      _pengontrolTransformasi.value = Matrix4.identity();
    });
  }

  Future<void> _simpanHasilEdit() async {
    setState(() => _sedangMenyimpan = true);

    try {
      final objekRender = _kunciKanvas.currentContext?.findRenderObject();
      if (objekRender is! RenderRepaintBoundary) {
        throw Exception('Kanvas foto belum siap disimpan.');
      }

      final gambar = await objekRender.toImage(pixelRatio: 2.0);
      final dataByte = await gambar.toByteData(format: ui.ImageByteFormat.png);
      if (dataByte == null) {
        throw Exception('Gagal mengonversi hasil foto.');
      }

      final folderDokumen = await getApplicationDocumentsDirectory();
      final namaBerkas =
          'produk_edit_${DateTime.now().millisecondsSinceEpoch}.png';
      final pathBaru = jalur.join(folderDokumen.path, namaBerkas);
      await File(pathBaru).writeAsBytes(dataByte.buffer.asUint8List());

      if (mounted) {
        Navigator.of(context).pop(pathBaru);
      }
    } catch (kesalahan) {
      setState(() => _sedangMenyimpan = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan foto: $kesalahan')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14181F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF14181F),
        foregroundColor: Colors.white,
        title: const Text(
          'Edit Foto Produk',
          style: TextStyle(color: Colors.white, fontSize: 18),
        ),
        actions: [
          TextButton(
            onPressed: _sedangMenyimpan ? null : _resetEditan,
            child: const Text(
              'Reset',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Pilihan rasio bingkai foto
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _pilihanRasio('1:1 Persegi', 1.0),
                const SizedBox(width: 8),
                _pilihanRasio('4:3 Produk', 4 / 3),
                const SizedBox(width: 8),
                _pilihanRasio('16:9 Lebar', 16 / 9),
              ],
            ),
          ),

          // Area pratinjau kanvas yang dapat digeser dan diperbesar
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: AspectRatio(
                  aspectRatio: _rasioBingkai,
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white54, width: 1.5),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: RepaintBoundary(
                      key: _kunciKanvas,
                      child: Container(
                        color: Colors.black,
                        child: InteractiveViewer(
                          transformationController: _pengontrolTransformasi,
                          minScale: 0.8,
                          maxScale: 4.0,
                          boundaryMargin: const EdgeInsets.all(80),
                          child: Center(
                            child: Transform.flip(
                              flipX: _balikHorizontal,
                              child: Transform.rotate(
                                angle: _jumlahPutar90 * (math.pi / 2),
                                child: Image.file(
                                  File(widget.pathFotoAsli),
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Cubit dengan 2 jari untuk zoom atau geser posisi foto di dalam bingkai.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white60, fontSize: 12),
            ),
          ),
          const SizedBox(height: 12),

          // Bilah tombol edit putar, balik, dan simpan
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            decoration: const BoxDecoration(
              color: Color(0xFF1D232D),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _tombolAlat(
                      ikon: Icons.rotate_left,
                      label: 'Putar Kiri',
                      saatDitekan: () => _putarFoto(-1),
                    ),
                    _tombolAlat(
                      ikon: Icons.rotate_right,
                      label: 'Putar Kanan',
                      saatDitekan: () => _putarFoto(1),
                    ),
                    _tombolAlat(
                      ikon: Icons.flip,
                      label: 'Balik',
                      aktif: _balikHorizontal,
                      saatDitekan: () {
                        setState(() => _balikHorizontal = !_balikHorizontal);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _sedangMenyimpan
                            ? null
                            : () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white38),
                        ),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _sedangMenyimpan ? null : _simpanHasilEdit,
                        style: FilledButton.styleFrom(
                          backgroundColor: TemaAplikasi.emasVip,
                          foregroundColor: TemaAplikasi.navyMerek,
                        ),
                        icon: _sedangMenyimpan
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.check),
                        label: const Text('Simpan Foto'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pilihanRasio(String label, double rasio) {
    final terpilih = (_rasioBingkai - rasio).abs() < 0.01;
    return ChoiceChip(
      label: Text(label),
      selected: terpilih,
      selectedColor: TemaAplikasi.emasVip,
      backgroundColor: const Color(0xFF252D3A),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: terpilih ? TemaAplikasi.navyMerek : Colors.white70,
      ),
      side: BorderSide.none,
      onSelected: (_) => setState(() => _rasioBingkai = rasio),
    );
  }

  Widget _tombolAlat({
    required IconData ikon,
    required String label,
    required VoidCallback saatDitekan,
    bool aktif = false,
  }) {
    return InkWell(
      onTap: saatDitekan,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              ikon,
              color: aktif ? TemaAplikasi.emasVip : Colors.white,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: aktif ? TemaAplikasi.emasVip : Colors.white70,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
