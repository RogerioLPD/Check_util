import 'package:checkutil/Mobile/Cadastros/pdf_helper_mobile.dart';
import 'package:checkutil/Services/equipamentos.dart';
import 'package:checkutil/Test/models/vehicle_qr_item.dart';
import 'package:checkutil/Test/services/vehicle_qr_service.dart';
import 'package:checkutil/Test/widgets/qrcode_card_vehicle.dart';
import 'package:checkutil/Web/Cadastros/pdf_helper_web.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:pdf/widgets.dart' as pw;

class ListQrcodeVeiculos extends StatefulWidget {
  const ListQrcodeVeiculos({super.key});

  @override
  State<ListQrcodeVeiculos> createState() => _ListQrcodeVeiculosState();
}

class _ListQrcodeVeiculosState extends State<ListQrcodeVeiculos> with TickerProviderStateMixin {
  final VehicleQRCodeService _service = VehicleQRCodeService();
  List<VehicleQRCodeItem> _qrCodes = [];
  bool _isLoading = true;

  late AnimationController _headerAnimController;
  late Animation<double> _headerSlideAnimation;
  late Animation<double> _headerFadeAnimation;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadQRCodes();
  }

  void _setupAnimations() {
    _headerAnimController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _headerSlideAnimation = Tween<double>(begin: -50, end: 0)
        .animate(CurvedAnimation(parent: _headerAnimController, curve: Curves.easeOutCubic));

    _headerFadeAnimation = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _headerAnimController, curve: Curves.easeIn));

    _headerAnimController.forward();
  }

  Future<void> _loadQRCodes() async {
    print(
        "⚠ UNIDADE NO LOAD => ${Provider.of<UnidadeProvider>(context, listen: false).unidadeSelecionada}");

    setState(() => _isLoading = true);

    final unidade = Provider.of<UnidadeProvider>(context, listen: false).unidadeSelecionada;

    final codes = await _service.getVeiculosByUnidade(unidade);

    setState(() {
      _qrCodes = codes;
      _isLoading = false;
    });
  }

  Future<void> _generateQrCodePdf(String imageUrl, String fileName) async {
    try {
      final response = await http.get(Uri.parse(imageUrl));

      if (response.statusCode != 200) {
        throw Exception('Falha ao carregar a imagem do QR Code.');
      }

      final pdf = pw.Document();
      final img = pw.MemoryImage(response.bodyBytes);

      pdf.addPage(
        pw.Page(
          build: (pw.Context context) => pw.Center(
            child: pw.Column(
              children: [
                pw.Text('QR Code do Veículo', style: pw.TextStyle(fontSize: 22)),
                pw.SizedBox(height: 20),
                pw.Image(img),
              ],
            ),
          ),
        ),
      );

      final bytes = await pdf.save();

      if (kIsWeb) {
        await savePdfWeb(bytes, fileName);
      } else {
        await savePdfMobile(bytes);
      }
    } catch (e) {
      debugPrint("Erro ao gerar PDF: $e");
    }
  }

  Future<void> _printQrCode(String imageUrl) async {
    try {
      final response = await http.get(Uri.parse(imageUrl));

      if (response.statusCode != 200) {
        throw Exception('Falha ao carregar a imagem do QR Code.');
      }

      final pdf = pw.Document();
      final img = pw.MemoryImage(response.bodyBytes);

      pdf.addPage(pw.Page(build: (context) => pw.Center(child: pw.Image(img))));

      final bytes = await pdf.save();

      if (kIsWeb) {
        await printQrCodeWeb(bytes);
      } else {
        await printQrCodeMobile(bytes);
      }
    } catch (e) {
      debugPrint("Erro ao imprimir: $e");
    }
  }

  Future<void> _deleteQrCode(String id) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Usuário não autenticado.');

      // Buscar empresaId do usuário
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

      final empresaId = userDoc.data()?['empresaId'];
      if (empresaId == null) throw Exception('empresaId não encontrado.');

      // Buscar unidade selecionada pelo Provider
      final unidadeSelecionada =
          Provider.of<UnidadeProvider>(context, listen: false).unidadeSelecionada;

      if (unidadeSelecionada == null) {
        throw Exception('Nenhuma unidade selecionada.');
      }

      // 🔥 Chamar o service corretamente com os 3 parâmetros
      await _service.deleteVeiculo(
        unidadeSelecionada,
        id,
        empresaId,
      );

      if (!mounted) return;

      // Remover localmente
      setState(() {
        _qrCodes.removeWhere((item) => item.id == id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('QR Code removido com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao remover: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

// mostra o diálogo de confirmação e chama _deleteQrCode quando confirmado

  @override
  void dispose() {
    _headerAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgGradient = isDark
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1E1E1E), Color(0xFF2D3436)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF8F9FA), Color(0xFFE9ECEF)],
          );

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: bgGradient),
        child: SafeArea(
          child: Column(
            children: [
              AnimatedBuilder(
                animation: _headerAnimController,
                builder: (context, child) => Transform.translate(
                  offset: Offset(0, _headerSlideAnimation.value),
                  child: Opacity(
                    opacity: _headerFadeAnimation.value,
                    child: child,
                  ),
                ),
                child: _buildHeader(isDark),
              ),
              Expanded(
                child: _isLoading ? _buildLoadingState() : _buildList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF6C5CE7), Color(0xFFA29BFE)]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.local_shipping_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'QR Codes de Veículos',
                  style: GoogleFonts.poppins(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF2D3436),
                  ),
                ),
                Text(
                  '${_qrCodes.length} códigos registrados',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: isDark ? Colors.grey[400] : Colors.grey[700],
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  Widget _buildList() {
    if (_qrCodes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.qr_code_2_rounded, size: 80, color: Colors.grey),
            const SizedBox(height: 20),
            Text(
              'Nenhum QR Code encontrado',
              style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      itemCount: _qrCodes.length,
      itemBuilder: (context, index) {
        final item = _qrCodes[index];

        return QRCodeCardVehicle(
          key: ValueKey(item.id),
          item: item,
          index: index,
          onPDF: () => _generateQrCodePdf(item.qrCodeUrl, '${item.placa}.pdf'),
          onPrint: () => _printQrCode(item.qrCodeUrl),
          onDelete: () => _showDeleteDialog(item),
        );
      },
    );
  }

  Future<void> _showDeleteDialog(VehicleQRCodeItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Excluir QR Code"),
        content: Text("Deseja excluir o QR Code do veículo ${item.placa}?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancelar")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Excluir"),
          )
        ],
      ),
    );

    if (confirm == true) {
      await _deleteQrCode(item.id);
    }
  }
}
