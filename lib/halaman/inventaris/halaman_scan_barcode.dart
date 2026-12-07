import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../konfigurasi/tema_aplikasi.dart';

/// Halaman pemindai kamera offline untuk membaca barcode atau QR Code SKU barang.
class HalamanScanBarcode extends StatefulWidget {
  final String judulHalaman;

  const HalamanScanBarcode({
    super.key,
    this.judulHalaman = 'Pindai Barcode / QR SKU',
  });

  @override
  State<HalamanScanBarcode> createState() => _HalamanScanBarcodeState();
}

class _HalamanScanBarcodeState extends State<HalamanScanBarcode>
    with WidgetsBindingObserver {
  final MobileScannerController _pengontrolKamera = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _sudahTerdeteksi = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState statusAplikasi) {
    // Jangan ganggu proses inisialisasi awal (termasuk saat dialog izin OS tampil)
    if (!_pengontrolKamera.value.hasCameraPermission || _sudahTerdeteksi) {
      return;
    }

    switch (statusAplikasi) {
      case AppLifecycleState.inactive:
        if (_pengontrolKamera.value.isRunning) {
          unawaited(_pengontrolKamera.stop());
        }
      case AppLifecycleState.resumed:
        if (!_pengontrolKamera.value.isRunning &&
            !_pengontrolKamera.value.isStarting) {
          unawaited(_pengontrolKamera.start());
        }
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        return;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pengontrolKamera.dispose();
    super.dispose();
  }

  void _tanganiHasilPindai(BarcodeCapture tangkapan) {
    if (_sudahTerdeteksi) {
      return;
    }

    for (final kode in tangkapan.barcodes) {
      final nilaiMentah = kode.rawValue?.trim();
      if (nilaiMentah != null && nilaiMentah.isNotEmpty) {
        _sudahTerdeteksi = true;
        unawaited(_pengontrolKamera.stop());
        Navigator.of(context).pop(nilaiMentah);
        return;
      }
    }
  }

  Future<void> _mulaiUlangKamera() async {
    if (_sudahTerdeteksi || _pengontrolKamera.value.isStarting) {
      return;
    }

    if (_pengontrolKamera.value.isRunning) {
      await _pengontrolKamera.stop();
    }

    if (mounted) {
      await _pengontrolKamera.start();
    }
  }

  String _pesanKesalahanKamera(MobileScannerException kesalahan) {
    switch (kesalahan.errorCode) {
      case MobileScannerErrorCode.permissionDenied:
        return 'Izin kamera belum diberikan. '
            'Aktifkan izin kamera di Pengaturan HP lalu tekan Coba Lagi.';
      case MobileScannerErrorCode.unsupported:
        return 'Perangkat ini tidak memiliki kamera yang dapat digunakan untuk memindai.';
      case MobileScannerErrorCode.controllerAlreadyInitialized:
      case MobileScannerErrorCode.controllerDisposed:
      case MobileScannerErrorCode.controllerUninitialized:
      case MobileScannerErrorCode.controllerInitializing:
      case MobileScannerErrorCode.controllerNotAttached:
      case MobileScannerErrorCode.genericError:
        return 'Kamera tidak dapat diakses (${kesalahan.errorCode.name}). '
            'Pastikan tidak ada aplikasi lain yang memakai kamera lalu coba lagi.';
    }
  }

  Future<void> _bukaDialogInputManual() async {
    final pengontrolSku = TextEditingController();
    final kodeManual = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Input Kode SKU Manual'),
        content: TextField(
          controller: pengontrolSku,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'Kode SKU / Barcode',
            hintText: 'Contoh: VIP-KOP-001',
          ),
          onSubmitted: (nilai) {
            final bersih = nilai.trim();
            if (bersih.isNotEmpty) {
              Navigator.of(ctx).pop(bersih);
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final bersih = pengontrolSku.text.trim();
              if (bersih.isNotEmpty) {
                Navigator.of(ctx).pop(bersih);
              }
            },
            child: const Text('Gunakan Kode'),
          ),
        ],
      ),
    );
    pengontrolSku.dispose();

    if (kodeManual != null && kodeManual.isNotEmpty && mounted) {
      _sudahTerdeteksi = true;
      unawaited(_pengontrolKamera.stop());
      Navigator.of(context).pop(kodeManual);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          widget.judulHalaman,
          style: const TextStyle(color: Colors.white, fontSize: 18),
        ),
        actions: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _pengontrolKamera,
            builder: (context, status, _) {
              final bisaNyalakanSenter =
                  status.isRunning &&
                  status.torchState != TorchState.unavailable &&
                  status.error == null;
              final lampuNyala = status.torchState == TorchState.on;

              return IconButton(
                onPressed: bisaNyalakanSenter
                    ? () => _pengontrolKamera.toggleTorch()
                    : null,
                tooltip: 'Lampu Senter',
                icon: Icon(
                  lampuNyala ? Icons.flash_on : Icons.flash_off,
                  color: bisaNyalakanSenter
                      ? (lampuNyala
                            ? TemaAplikasi.peringatanAmber
                            : Colors.white)
                      : Colors.white38,
                ),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _pengontrolKamera,
            onDetect: _tanganiHasilPindai,
            // Bingkai bidik hanya tampil saat pratinjau kamera aktif
            overlayBuilder: (context, _) {
              return Center(
                child: Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: TemaAplikasi.hijauLembut,
                      width: 2.5,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              );
            },
            errorBuilder: (context, kesalahan) {
              final detailKesalahan = kesalahan.errorDetails?.message?.trim();

              return Center(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 160),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.no_photography_outlined,
                        color: Colors.white70,
                        size: 48,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _pesanKesalahanKamera(kesalahan),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                      if (detailKesalahan != null &&
                          detailKesalahan.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          detailKesalahan,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _mulaiUlangKamera,
                        style: FilledButton.styleFrom(
                          backgroundColor: TemaAplikasi.hijauLembut,
                          foregroundColor: TemaAplikasi.primerHijau,
                        ),
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 32,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Arahkan kamera ke barcode kemasan atau stiker QR produk. '
                    'Pemindaian berjalan 100% offline di perangkat ini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _bukaDialogInputManual,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                      minimumSize: const Size(double.infinity, 44),
                    ),
                    icon: const Icon(Icons.keyboard_alt_outlined, size: 18),
                    label: const Text('Ketik Kode SKU Manual'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
