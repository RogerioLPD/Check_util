import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../Services/checklist_finalizado_provider.dart';

class RelatoriosVeiculos extends StatefulWidget {
  const RelatoriosVeiculos({super.key});

  @override
  State<RelatoriosVeiculos> createState() => _RelatoriosVeiculosState();
}

class _RelatoriosVeiculosState extends State<RelatoriosVeiculos> with TickerProviderStateMixin {
  DateTimeRange? _selectedRange;
  List<DocumentSnapshot> _checklists = [];
  bool _isLoading = false;

  late AnimationController _headerAnimController;
  late Animation<double> _headerSlideAnimation;
  late Animation<double> _headerFadeAnimation;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadAll();
  }

  void _setupAnimations() {
    _headerAnimController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _headerSlideAnimation = Tween<double>(begin: -50, end: 0).animate(
      CurvedAnimation(parent: _headerAnimController, curve: Curves.easeOutCubic),
    );

    _headerFadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _headerAnimController, curve: Curves.easeIn),
    );

    _headerAnimController.forward();
  }

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    final userDoc = await FirebaseFirestore.instance.collection("users").doc(user.uid).get();
    final empresaId = userDoc.data()?["empresaId"];

    if (empresaId == null) {
      setState(() => _isLoading = false);
      return;
    }

    Query query = FirebaseFirestore.instance
        .collection("Empresas")
        .doc(empresaId)
        .collection("Veiculos_finalizados")
        // Observação: seu campo no banco parece ser `dataFinalizacao`. Ajuste se necessário.
        .orderBy("dataFinalizacao", descending: true);

    if (_selectedRange != null) {
      query = query
          .where("dataFinalizacao",
              isGreaterThanOrEqualTo: Timestamp.fromDate(_selectedRange!.start))
          .where("dataFinalizacao", isLessThanOrEqualTo: Timestamp.fromDate(_selectedRange!.end));
    }

    final snap = await query.get();
    _checklists = snap.docs;

    setState(() => _isLoading = false);
  }

  Future<void> _selectDate() async {
    DateTimeRange? range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: _selectedRange,
      locale: const Locale("pt", "BR"),
    );

    if (range != null) {
      setState(() => _selectedRange = range);
      await _loadAll();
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
                child: _buildHeader(isDark),
              ),
              Expanded(child: _isLoading ? _buildLoading() : _buildList()),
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
              gradient: const LinearGradient(
                colors: [Color(0xFF6C5CE7), Color(0xFFA29BFE)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.description_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Relatórios de Veículos',
                  style: GoogleFonts.poppins(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF2D3436),
                  ),
                ),
                Text(
                  _selectedRange == null
                      ? "Selecione um período"
                      : "${DateFormat('dd/MM/yyyy').format(_selectedRange!.start)}  →  ${DateFormat('dd/MM/yyyy').format(_selectedRange!.end)}",
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: isDark ? Colors.grey[400] : Colors.grey[700],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.calendar_month, size: 28),
            onPressed: _selectDate,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 28),
            onPressed: _loadAll,
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return const Center(child: CircularProgressIndicator());
  }

  Widget _buildList() {
    if (_checklists.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.inbox_rounded, size: 80, color: Colors.grey),
            const SizedBox(height: 20),
            Text(
              'Nenhum relatório encontrado',
              style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      itemCount: _checklists.length,
      itemBuilder: (context, index) {
        final c = _checklists[index];
        final data = c.data() as Map<String, dynamic>;

        return _reportCard(data, c.id);
      },
    );
  }

  Widget _reportCard(Map<String, dynamic> data, String id) {
    // seu campo real parece ser dataFinalizacao -- usa esse se existir
    final ts = data["dataFinalizacao"] as Timestamp?;
    final dt = ts != null ? ts.toDate() : DateTime.now();
    final placa = data["placa"] ?? "Sem placa";

    return GestureDetector(
      onTap: () => _openReport(id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            colors: [Color(0xFF0984E3), Color(0xFF74B9FF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Row(
          children: [
            const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 42),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    placa,
                    style: GoogleFonts.poppins(
                        fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Finalizado em ${DateFormat('dd/MM/yyyy – HH:mm').format(dt)}",
                    style: GoogleFonts.inter(fontSize: 14, color: Colors.white70),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white),
          ],
        ),
      ),
    );
  }

  Future<void> _openReport(String checklistId) async {
    final provider = Provider.of<ChecklistFinalizadoProvider>(context, listen: false);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

    final empresaId = userDoc.data()?['empresaId'];

    await provider.carregarChecklist(
      empresaId: empresaId,
      checklistId: checklistId,
    );

    if (!mounted) return;

    // 📌 Agora abre como DIALOG (modal)
    await showDialog(
      context: context,
      barrierDismissible: false, // não pode fechar tocando fora
      builder: (_) {
        return Dialog(
          insetPadding: EdgeInsets.all(20),
          child: SizedBox(
            width: double.infinity,
            height: MediaQuery.of(context).size.height * 0.85,
            child: const ReportDetailScreen(),
          ),
        );
      },
    );
  }
}

/// ========================================================================
/// TELA DE DETALHES DO RELATÓRIO
/// ========================================================================
class ReportDetailScreen extends StatelessWidget {
  const ReportDetailScreen({super.key});

  /// ============================================================
  ///  GERAÇÃO DO PDF (Mantive exatamente como estava)
  /// ============================================================
  Future<Uint8List> _buildPdfBytes(BuildContext context) async {
    final provider = Provider.of<ChecklistFinalizadoProvider>(context, listen: false);
    final dados = provider.checklist;
    final itens = provider.itens;

    // Pré-carrega imagens dos itens
    final List<pw.ImageProvider?> itemImages = [];
    for (var item in itens) {
      final url = (item['imagem'] ?? '').toString();
      if (url.isNotEmpty) {
        try {
          final img = await networkImage(url);
          itemImages.add(img);
        } catch (e) {
          itemImages.add(null);
        }
      } else {
        itemImages.add(null);
      }
    }

    // Assinatura
    pw.ImageProvider? assinaturaImage;
    final assinaturaUrl = (dados?['assinaturaUrl'] ?? '').toString();
    if (assinaturaUrl.isNotEmpty) {
      try {
        assinaturaImage = await networkImage(assinaturaUrl);
      } catch (e) {
        assinaturaImage = null;
      }
    }

    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(18),
        build: (pw.Context ctx) {
          final List<pw.Widget> children = [];

          children.add(
            pw.Center(
              child: pw.Text(
                "RELATÓRIO DE CHECKLIST",
                style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
              ),
            ),
          );

          children.add(pw.SizedBox(height: 12));

          // Dados
          children.add(
            pw.Text("Informações do Veículo",
                style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          );
          children.add(pw.Text("Placa: ${dados?['placa']}"));
          children.add(pw.Text("Tipo: ${dados?['tipoVeiculo'] ?? dados?['tipo']}"));
          children.add(pw.Text("Usuário: ${dados?['usuario']?['nome'] ?? dados?['motorista']}"));

          children.add(pw.SizedBox(height: 12));

          // Itens
          children.add(
            pw.Text("Itens do Checklist",
                style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          );
          children.add(pw.SizedBox(height: 8));

          for (int i = 0; i < itens.length; i++) {
            final item = itens[i];
            final img = itemImages[i];

            children.add(
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(vertical: 6),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(item["item"] ?? "",
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 4),
                    if ((item['descricao'] ?? '').toString().isNotEmpty)
                      pw.Text("Descrição: ${item['descricao']}"),
                    pw.Text("Status: ${item['status']}"),
                    if ((item['comentario'] ?? '').toString().isNotEmpty)
                      pw.Text("Comentário: ${item['comentario']}"),
                    pw.SizedBox(height: 6),
                    if (img != null)
                      pw.Center(
                        child: pw.Container(
                          constraints: const pw.BoxConstraints(maxHeight: 220, maxWidth: 420),
                          child: pw.Image(img, fit: pw.BoxFit.contain),
                        ),
                      )
                  ],
                ),
              ),
            );
            children.add(pw.Divider());
          }

          // Assinatura
          if (assinaturaImage != null) {
            children.add(pw.SizedBox(height: 12));
            children
                .add(pw.Text("Assinatura:", style: pw.TextStyle(fontWeight: pw.FontWeight.bold)));
            children.add(pw.Center(child: pw.Image(assinaturaImage, height: 90)));
          }

          return children;
        },
      ),
    );

    return pdf.save();
  }

  Future<void> _gerarPDF(BuildContext context) async {
    final bytes = await _buildPdfBytes(context);
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }

  Future<void> _imprimir(BuildContext context) async {
    final bytes = await _buildPdfBytes(context);
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }

  /// ============================================================
  ///  INTERFACE MODERNA — AGORA EM FORMATO DE DIALOG
  /// ============================================================
  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ChecklistFinalizadoProvider>(context);

    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final dados = provider.checklist;
    final itens = provider.itens;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final dialogBgGradient = isDark
        ? const LinearGradient(
            colors: [
              Color(0xFF1E1E1E),
              Color(0xFF2D3436),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
        : const LinearGradient(
            colors: [
              Color(0xFFF8F9FA),
              Color(0xFFE9ECEF),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );

    final cardColor = isDark ? const Color(0xFF2D3436) : Colors.white;

    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      backgroundColor: Colors.transparent,
      child: TweenAnimationBuilder(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutBack,
        tween: Tween<double>(begin: 0.85, end: 1),
        builder: (context, value, child) {
          return Transform.scale(scale: value, child: child);
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Container(
            height: MediaQuery.of(context).size.height * 0.85,
            decoration: BoxDecoration(
              gradient: dialogBgGradient,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  blurRadius: 20,
                  spreadRadius: 2,
                  offset: const Offset(0, 6),
                  color: Colors.black.withOpacity(0.2),
                )
              ],
            ),
            child: Column(
              children: [
                // --- CABEÇALHO ---
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF0984E3), Color(0xFF74B9FF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Relatório do Veículo",
                        style: GoogleFonts.poppins(
                          fontSize: 20,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),

                // --- CONTEÚDO ---
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Text(
                        "Placa: ${dados?['placa']}",
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Tipo: ${dados?['tipoVeiculo'] ?? dados?['tipo']}",
                        style: TextStyle(color: isDark ? Colors.white70 : Colors.black87),
                      ),
                      Text(
                        "Usuário: ${dados?['usuario']?['nome'] ?? dados?['motorista']}",
                        style: TextStyle(color: isDark ? Colors.white70 : Colors.black87),
                      ),
                      const SizedBox(height: 20),

                      // Assinatura
                      // Assinatura
                      if ((dados?['assinaturaUrl'] ?? '').toString().isNotEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Assinatura:",
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 10),

                            // 🎨 Moldura elegante
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),

                                // ⭐ Borda dourada suave
                                border: Border.all(
                                  color: const Color(0xFFE4C776),
                                  width: 2,
                                ),

                                // 🌟 Sombra elegante
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.08),
                                    offset: const Offset(0, 4),
                                    blurRadius: 12,
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  dados!['assinaturaUrl'],
                                  height: 140,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),

                            const SizedBox(height: 22),
                          ],
                        ),

                      Text(
                        "Itens do Checklist:",
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // --- LISTA DE ITENS ---
                      ...itens.map((e) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: cardColor,
                            boxShadow: [
                              BoxShadow(
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                                color: Colors.black.withOpacity(0.1),
                              )
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                e["item"] ?? "",
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white : Colors.black,
                                ),
                              ),
                              const SizedBox(height: 6),
                              if ((e['descricao'] ?? '').toString().isNotEmpty)
                                Text(
                                  "Descrição: ${e['descricao']}",
                                  style: TextStyle(color: isDark ? Colors.white70 : Colors.black87),
                                ),
                              Text(
                                "Status: ${e['status']}",
                                style: TextStyle(color: isDark ? Colors.white70 : Colors.black87),
                              ),
                              if ((e['comentario'] ?? '').toString().isNotEmpty)
                                Text(
                                  "Comentário: ${e['comentario']}",
                                  style: TextStyle(color: isDark ? Colors.white70 : Colors.black87),
                                ),
                              const SizedBox(height: 10),
                              if ((e['imagem'] ?? '').toString().isNotEmpty)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: Image.network(
                                    e['imagem'],
                                    height: 160,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),

                // --- BOTÕES FINAL ---
                Container(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          backgroundColor: const Color(0xFF0984E3),
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.picture_as_pdf),
                        label: const Text("Gerar PDF"),
                        onPressed: () => _gerarPDF(context),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          backgroundColor: isDark ? Colors.white10 : Colors.grey.shade200,
                        ),
                        icon: Icon(
                          Icons.print,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                        label: Text(
                          "Imprimir",
                          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                        ),
                        onPressed: () => _imprimir(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
