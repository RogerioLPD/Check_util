// lib/Test/widgets/qrcode_card_local.dart

import 'package:checkutil/Test/models/local.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class QRCodeCardLocal extends StatefulWidget {
  final LocalQRCodeItem item;
  final int index;
  final VoidCallback onPDF;
  final VoidCallback onPrint;
  final VoidCallback onDelete;

  const QRCodeCardLocal({
    super.key,
    required this.item,
    required this.index,
    required this.onPDF,
    required this.onPrint,
    required this.onDelete,
  });

  @override
  State<QRCodeCardLocal> createState() => _QRCodeCardLocalState();
}

class _QRCodeCardLocalState extends State<QRCodeCardLocal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _slideAnimation;
  late final Animation<double> _fadeAnimation;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: Duration(milliseconds: 400 + (widget.index * 80)),
      vsync: this,
    );

    _scaleAnimation = Tween(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _slideAnimation = Tween(begin: 50.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    _fadeAnimation = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Quantidade de itens do checklist
  int get checklistCount => widget.item.checklist.length;

  /// Status texto
  String get statusText => widget.item.status.name;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, _slideAnimation.value),
        child: Opacity(
          opacity: _fadeAnimation.value,
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: MouseRegion(
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            transform: Matrix4.identity()..translate(0.0, _isHovered ? -6.0 : 0.0),
            child: Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF2D3436) : Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: _isHovered
                        ? const Color(0xFF6C5CE7).withAlpha(80)
                        : Colors.black.withAlpha(isDark ? 120 : 30),
                    blurRadius: _isHovered ? 24 : 16,
                    offset: Offset(0, _isHovered ? 12 : 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Column(
                  children: [
                    _buildImageSection(isDark),
                    _buildContentSection(isDark),
                    _buildActionButtons(isDark),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================
  // 🔥 IMAGEM + BADGES
  // ===========================================================

  Widget _buildImageSection(bool isDark) {
    return Container(
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF6C5CE7).withAlpha(40),
            const Color(0xFFA29BFE).withAlpha(30),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(30),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: _buildImage(),
            ),
          ),

          /// Badge Nome do Local
          Positioned(
            top: 16,
            right: 16,
            child: _buildBadge(
              widget.item.nomeLocal,
              const Color(0xFF00B894),
            ),
          ),

          /// Badge Status
          /*Positioned(
            bottom: 16,
            right: 16,
            child: _buildBadge(
              statusText.toUpperCase(),
              widget.item.isRealizado ? const Color(0xFF00B894) : const Color(0xFFD63031),
            ),
          ),*/
        ],
      ),
    );
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, color.withAlpha(180)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text.isNotEmpty ? text : "—",
        style: GoogleFonts.jetBrainsMono(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildImage() {
    final imageUrl = widget.item.qrCodeUrl;

    if (imageUrl.isEmpty) {
      return const Icon(
        Icons.qr_code_2_rounded,
        size: 80,
        color: Colors.grey,
      );
    }

    return Image.network(
      imageUrl,
      width: 140,
      height: 140,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, size: 80, color: Colors.grey),
    );
  }

  // ===========================================================
  // 🔥 CONTEÚDO
  // ===========================================================

  Widget _buildContentSection(bool isDark) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          _buildInfoRow(
            Icons.location_on_rounded,
            'Local',
            widget.item.nomeLocal,
            const Color(0xFFFF6B6B),
            isDark,
          ),
          const SizedBox(height: 16),
          _buildInfoRow(
            Icons.apartment_rounded,
            'Unidade',
            widget.item.unidade,
            const Color(0xFF0984E3),
            isDark,
          ),
          const SizedBox(height: 16),

          /// Checklist agora correto
          _buildInfoRow(
            Icons.list_alt_rounded,
            'Checklist',
            "$checklistCount itens cadastrados",
            const Color(0xFF6C5CE7),
            isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value,
    Color color,
    bool isDark,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withAlpha(40),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF636E72),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value.isNotEmpty ? value : 'Não informado',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xFF2D3436),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ===========================================================
  // 🔥 BOTÕES
  // ===========================================================

  Widget _buildActionButtons(bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF8F9FA),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildButton(
              Icons.picture_as_pdf_rounded,
              'PDF',
              const Color(0xFFFF6B6B),
              widget.onPDF,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildButton(
              Icons.print_rounded,
              'Imprimir',
              const Color(0xFF6C5CE7),
              widget.onPrint,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildButton(
              Icons.delete_rounded,
              'Deletar',
              const Color(0xFFD63031),
              widget.onDelete,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildButton(
    IconData icon,
    String label,
    Color color,
    VoidCallback onPressed,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: color.withAlpha(40),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: color.withAlpha(120),
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 6),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
