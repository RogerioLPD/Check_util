import 'package:checkutil/Mobile/Cadastros/pdf_helper_mobile.dart';
import 'package:checkutil/Services/equipamentos.dart';
import 'package:checkutil/Test/models/qrcode_item.dart';
import 'package:checkutil/Test/services/qrcode_service.dart';
import 'package:checkutil/Test/widgets/qrcode_card.dart';
import 'package:checkutil/Web/Cadastros/pdf_helper_web.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:pdf/widgets.dart' as pw;
import 'package:provider/provider.dart';
// Import necessário para kIsWeb

class QRCodeListScreen extends StatefulWidget {
  const QRCodeListScreen({super.key});

  @override
  State<QRCodeListScreen> createState() => _QRCodeListScreenState();
}

class _QRCodeListScreenState extends State<QRCodeListScreen> with TickerProviderStateMixin {
  final QRCodeService _service = QRCodeService();
  List<QRCodeItem> _qrCodes = [];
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
    _headerSlideAnimation = Tween<double>(
      begin: -50,
      end: 0,
    ).animate(CurvedAnimation(parent: _headerAnimController, curve: Curves.easeOutCubic));
    _headerFadeAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _headerAnimController, curve: Curves.easeIn));
    _headerAnimController.forward();
  }

  Future<void> _loadQRCodes() async {
    setState(() => _isLoading = true);

    final unidade = Provider.of<UnidadeProvider>(context, listen: false).unidadeSelecionada;

    final codes = await _service.getQRCodesByEquipamentos(unidade!);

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
      final image = pw.MemoryImage(response.bodyBytes);

      pdf.addPage(
        pw.Page(
          build: (pw.Context context) => pw.Center(
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text('QR Code', style: pw.TextStyle(fontSize: 24)),
                pw.SizedBox(height: 20),
                pw.Image(image),
              ],
            ),
          ),
        ),
      );

      final pdfBytes = await pdf.save();

      if (kIsWeb) {
        // Chama a função do helper web
        await savePdfWeb(pdfBytes, fileName);
      } else {
        // Chama a função do helper mobile
        await savePdfMobile(pdfBytes);
      }
    } catch (e) {
      debugPrint('Erro ao gerar o PDF: $e');
    }
  }

  Future<void> _printQrCode(String imageUrl) async {
    try {
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode != 200) {
        throw Exception('Falha ao carregar a imagem do QR Code.');
      }

      final pdf = pw.Document();
      final image = pw.MemoryImage(response.bodyBytes);

      pdf.addPage(pw.Page(build: (pw.Context context) => pw.Center(child: pw.Image(image))));

      final pdfBytes = await pdf.save();

      if (kIsWeb) {
        // Chama a função do helper web
        await printQrCodeWeb(pdfBytes);
      } else {
        // Chama a função do helper mobile
        await printQrCodeMobile(pdfBytes);
      }

      debugPrint('QR Code enviado para impressão.');
    } catch (e) {
      debugPrint('Erro ao imprimir o QR Code: $e');
    }
  }

  Future<void> _deleteQrCodes(String documentId) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) throw Exception('Usuário não autenticado.');

      final qrCodesRef = FirebaseFirestore.instance
          .collection('QRCODES')
          .doc(userId)
          .collection('user_qr_codes')
          .doc(documentId);

      await qrCodesRef.delete();
      debugPrint('QR Code deletado com sucesso.');
    } catch (e) {
      debugPrint('Erro ao deletar o QR Code: $e');
    }
  }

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
                  child: Opacity(opacity: _headerFadeAnimation.value, child: child),
                ),
                child: _buildHeader(context, isDark),
              ),
              Expanded(child: _isLoading ? _buildLoadingState() : _buildQRCodeList()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF6C5CE7), Color(0xFFA29BFE)]),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6C5CE7).withValues(alpha: 0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(Icons.qr_code_scanner_rounded, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Meus QR Codes',
                      style: GoogleFonts.poppins(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF2D3436),
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      '${_qrCodes.length} códigos registrados',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: isDark ? const Color(0xFFB0B0B0) : const Color(0xFF636E72),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF6C5CE7), Color(0xFFA29BFE)]),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6C5CE7).withValues(alpha: 0.4),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
          ),
          const SizedBox(height: 24),
          Text(
            'Carregando QR Codes...',
            style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildQRCodeList() {
    if (_qrCodes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: const Color(0xFF6C5CE7).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.qr_code_2_rounded,
                size: 80,
                color: const Color(0xFF6C5CE7).withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Nenhum QR Code encontrado',
              style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Adicione seu primeiro código',
              style: GoogleFonts.inter(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
      itemCount: _qrCodes.length,
      itemBuilder: (context, index) {
        final item = _qrCodes[index];
        return QRCodeCard(
          key: ValueKey(item.id),
          item: item,
          index: index,
          onPDF: () => _generateQrCodePdf(item.imageUrl, '${item.tag}.pdf'),
          onPrint: () => _printQrCode(item.imageUrl),
          onDelete: () => _showDeleteDialog(item),
        );
      },
    );
  }

  Future<void> _showDeleteDialog(QRCodeItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Confirmar exclusão', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        content: Text(
          'Deseja realmente excluir o QR Code ${item.tag}?',
          style: GoogleFonts.inter(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancelar', style: GoogleFonts.inter(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF6B6B),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Excluir', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _deleteQrCodes(item.id);
    }
  }
}
