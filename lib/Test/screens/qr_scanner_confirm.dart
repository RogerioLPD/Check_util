import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Mobile/User%20Inspect/final_equipamento.dart';
import 'package:checkutil/Mobile/User%20Inspect/final_local.dart';
import 'package:checkutil/Mobile/User%20Inspect/home_userinspect.dart';
import 'package:checkutil/Mobile/User/homeuser_mobile.dart';
import 'package:checkutil/New/screens/success_screen.dart';
import 'package:checkutil/Web/Veiculos/user_motorista.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';

class QrScannerConfirmPage extends StatefulWidget {
  const QrScannerConfirmPage({super.key});

  @override
  State<QrScannerConfirmPage> createState() => _QrScannerConfirmPageState();
}

class _QrScannerConfirmPageState extends State<QrScannerConfirmPage> {
  String? scannedCode;

  bool _torchOn = false;
  bool _cameraFront = false;
  bool _isProcessing = false;

  late final MobileScannerController _scannerController;

  @override
  void initState() {
    super.initState();

    _scannerController = MobileScannerController(
      facing: CameraFacing.back,
      torchEnabled: false,
      detectionSpeed: DetectionSpeed.noDuplicates,
      formats: const [BarcodeFormat.qrCode],
    );
  }

  Future<bool> _isOnline() async {
    final result = await Connectivity().checkConnectivity();
    return result != ConnectivityResult.none;
  }

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          "Escanear QR Code",
          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white),
        ),
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          /// 📷 CAMERA
          Expanded(
            flex: 3,
            child: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(
                  controller: _scannerController,
                  onDetect: (capture) {
                    if (_isProcessing) return;

                    final barcode = capture.barcodes.isNotEmpty ? capture.barcodes.first : null;

                    final value = barcode?.rawValue;
                    if (value == null) return;

                    setState(() => scannedCode = value);
                    _handleScanResult(value);
                  },
                ),

                /// 🔲 Overlay
                IgnorePointer(
                  child: Center(
                    child: Container(
                      width: 260,
                      height: 260,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: LightModeColors.lightPrimary,
                          width: 4,
                        ),
                      ),
                    ),
                  ),
                ),

                /// 🎛 Controles
                Positioned(
                  bottom: 16,
                  left: 16,
                  right: 16,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _ControlChip(
                        icon: _torchOn ? Icons.flash_on : Icons.flash_off,
                        label: _torchOn ? "Flash ligado" : "Flash desligado",
                        onTap: () {
                          setState(() => _torchOn = !_torchOn);
                          _scannerController.toggleTorch();
                        },
                      ),
                      _ControlChip(
                        icon: Icons.cameraswitch,
                        label: _cameraFront ? "Frontal" : "Traseira",
                        onTap: () {
                          setState(() => _cameraFront = !_cameraFront);
                          _scannerController.switchCamera();
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          /// 📄 Info
          Expanded(
            flex: 1,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.qr_code_scanner,
                    size: 48,
                    color: LightModeColors.lightPrimary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    scannedCode != null ? "Código Escaneado:" : "Posicione o QR Code na área",
                    style:
                        Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey[600]),
                  ),
                  if (scannedCode != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      scannedCode!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: LightModeColors.lightPrimary,
                          ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// =====================================================
  /// ✅ PROCESSA QR EQUIPAMENTO OU LOCAL
  /// =====================================================
  Future<void> _handleScanResult(String scanData) async {
    if (_isProcessing) return;
    _isProcessing = true;

    try {
      debugPrint("QR escaneado: $scanData");

      final uri = Uri.tryParse(scanData);
      if (uri != null && uri.hasScheme) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }

      final Map<String, dynamic> decoded = jsonDecode(scanData);

      final bool online = await _isOnline();

      /// =====================================================
      /// ✅ QR → EQUIPAMENTO
      /// =====================================================
      if (decoded.containsKey("tag")) {
        final tag = decoded["tag"];
        final unidade = decoded["unidade"];

        if (online) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => FinalEquipamento(),
            ),
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => HomeUserMobile(unidade: unidade),
            ),
          );
        }

        return;
      }

      /// =====================================================
      /// ✅ QR → LOCAL
      /// =====================================================
      if (decoded.containsKey("nomeLocal")) {
        final nomeLocal = decoded["nomeLocal"];
        final unidade = decoded["unidade"];

        if (online) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => FinalLocal(),
            ),
          );
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => FinalLocal(),
            ),
          );
        }

        return;
      }

      /// =====================================================
      /// 🚗 MOTORISTA (não mexer)
      /// =====================================================
      if (decoded.containsKey("placa")) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => SuccessScreen(),
          ),
        );

        return;
      }

      debugPrint("QR inválido: $decoded");
    } catch (e) {
      debugPrint("Erro ao ler QR: $e");

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erro ao ler QR Code: $e")),
      );
    } finally {
      await Future.delayed(const Duration(seconds: 1));
      _isProcessing = false;
    }
  }
}

/// =====================================================
/// 🎛 CHIP CONTROLE
/// =====================================================
class _ControlChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ControlChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.4),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(color: Colors.white)),
          ],
        ),
      ),
    );
  }
}
