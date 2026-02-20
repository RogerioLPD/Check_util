import 'dart:typed_data';
import 'package:checkutil/Services/empresa_provider.dart';
import 'package:checkutil/Services/equipamento_finalizado.dart';
import 'package:checkutil/Services/equipamentos.dart';
import 'package:checkutil/Services/unidades_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'dart:convert';

class RelatoriosEquipamentos extends StatefulWidget {
  const RelatoriosEquipamentos({super.key});

  @override
  State<RelatoriosEquipamentos> createState() => _RelatoriosEquipamentosState();
}

class _RelatoriosEquipamentosState extends State<RelatoriosEquipamentos>
    with TickerProviderStateMixin {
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

    // 🔹 Escuta mudanças na unidade
    final unidadeProvider = Provider.of<UnidadeProvider>(context, listen: false);
    unidadeProvider.addListener(_onUnidadeChanged);

    // 🔹 Carrega inicial
    _loadAll(unidadeProvider.unidadeSelecionada);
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

  void _onUnidadeChanged() {
    final unidadeProvider = Provider.of<UnidadeProvider>(context, listen: false);
    _loadAll(unidadeProvider.unidadeSelecionada);
  }

  Future<void> _loadAll(String? unidadeSelecionada) async {
    if (unidadeSelecionada == null || unidadeSelecionada.isEmpty) return;

    setState(() => _isLoading = true);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }

    final userDoc = await FirebaseFirestore.instance.collection("users").doc(user.uid).get();
    final empresaId = userDoc.data()?["empresaId"];
    if (empresaId == null || empresaId.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      Query query = FirebaseFirestore.instance
          .collection("Empresas")
          .doc(empresaId)
          .collection("Checklist_finalizados")
          .where("unidade", isEqualTo: unidadeSelecionada);

      if (_selectedRange != null) {
        query = query
            .where(
              "dataFinalizacao",
              isGreaterThanOrEqualTo: Timestamp.fromDate(_selectedRange!.start),
            )
            .where(
              "dataFinalizacao",
              isLessThanOrEqualTo: Timestamp.fromDate(_selectedRange!.end),
            );
      }

      final snap = await query.get();
      _checklists = snap.docs;

      _checklists.sort((a, b) {
        final da = (a["dataFinalizacao"] as Timestamp).toDate();
        final db = (b["dataFinalizacao"] as Timestamp).toDate();
        return db.compareTo(da);
      });

      print("✅ Relatórios encontrados: ${_checklists.length}");
    } catch (e) {
      print("Erro ao carregar relatórios: $e");
    }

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
      final unidadeProvider = Provider.of<UnidadeProvider>(context, listen: false);
      _loadAll(unidadeProvider.unidadeSelecionada);
    }
  }

  @override
  void dispose() {
    _headerAnimController.dispose();
    Provider.of<UnidadeProvider>(context, listen: false).removeListener(_onUnidadeChanged);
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
    final unidadeProvider = Provider.of<UnidadeProvider>(context);
    final unidadeSelecionada = unidadeProvider.unidadeSelecionada ?? "Selecione a unidade";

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
                  'Relatórios de Equipamentos',
                  style: GoogleFonts.poppins(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF2D3436),
                  ),
                ),
                Text(
                  unidadeSelecionada,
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
            onPressed: () {
              final unidadeProvider = Provider.of<UnidadeProvider>(context, listen: false);
              _loadAll(unidadeProvider.unidadeSelecionada);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() => const Center(child: CircularProgressIndicator());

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
    final ts = data["dataFinalizacao"] as Timestamp?;
    final dt = ts != null ? ts.toDate() : DateTime.now();
    final tag = data["tag"] ?? "Sem tag";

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
                    tag,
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
    final provider = Provider.of<EquipamentoFinalizado>(context, listen: false);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    final empresaId = userDoc.data()?['empresaId'];
    if (empresaId == null) return;

    await provider.carregarChecklist(
      empresaId: empresaId,
      checklistId: checklistId,
    );

    if (!mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return Dialog(
          insetPadding: const EdgeInsets.all(20),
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
    final provider = Provider.of<EquipamentoFinalizado>(context, listen: false);

    final empresaProvider = Provider.of<EmpresaProvider>(context, listen: false);
    final unidadeProvider = Provider.of<UnidadeListaProvider>(context, listen: false);

    final dados = provider.checklist;
    final itens = provider.itens;
    final equipamento = provider.equipamento;

    if (dados == null) return Uint8List(0);

    final dadosSafe = dados;

    // ============================================================
    // ✅ DATA FINALIZAÇÃO
    // ============================================================

    final tsFinalizacao = dadosSafe['dataFinalizacao'] as Timestamp?;
    final dataFinalizacao = tsFinalizacao?.toDate();

    final dataFormatada = dataFinalizacao != null
        ? DateFormat("dd/MM/yyyy - HH:mm").format(dataFinalizacao)
        : "Não informada";

    // ============================================================
// ✅ GARANTIR EQUIPAMENTO CARREGADO
// ============================================================

    Map<String, dynamic>? equipamentoCompleto = equipamento;

    if (equipamentoCompleto == null) {
      print("⚠️ Equipamento não veio no provider, buscando no Firestore...");

      final tag = dadosSafe['tag'];

      if (tag != null && tag.toString().isNotEmpty) {
        final user = FirebaseAuth.instance.currentUser;

        if (user != null) {
          final userDoc = await FirebaseFirestore.instance.collection("users").doc(user.uid).get();

          final empresaId = userDoc.data()?["empresaId"];

          if (empresaId != null) {
            final equipQuery = await FirebaseFirestore.instance
                .collection("Empresas")
                .doc(empresaId)
                .collection("Equipamentos")
                .where("tag", isEqualTo: tag)
                .limit(1)
                .get();

            if (equipQuery.docs.isNotEmpty) {
              equipamentoCompleto = equipQuery.docs.first.data();
              print("✅ Equipamento carregado do Firestore: $equipamentoCompleto");
            } else {
              print("❌ Nenhum equipamento encontrado com tag: $tag");
            }
          }
        }
      }
    }

    // ============================================================
    // ✅ GARANTIR EMPRESA CARREGADA
    // ============================================================

    if (empresaProvider.empresas.isEmpty) {
      print("⚠️ Empresa ainda não carregada → carregando...");
      await empresaProvider.fetchEmpresas();
    }

    EmpresaModel? empresa;

    if (empresaProvider.empresas.isNotEmpty) {
      empresa = empresaProvider.empresas.first;
      print("✅ Empresa usada no PDF: ${empresa.nome}");
    }

    // ============================================================
    // ✅ GARANTIR UNIDADE CARREGADA
    // ============================================================

    if (unidadeProvider.unidades.isEmpty) {
      print("⚠️ Unidade ainda não carregada → carregando...");
      await unidadeProvider.fetchUnidades();
    }

    UnidadeModel? unidade;

    if (unidadeProvider.unidades.isNotEmpty) {
      unidade = unidadeProvider.unidades.first;
      print("✅ Unidade usada no PDF: ${unidade.nome}");
    }

    // ============================================================
    // ✅ DADOS EMPRESA
    // ============================================================

    final nomeEmpresa = empresa?.nome ?? "Empresa não carregada";
    final enderecoEmpresa = empresa?.endereco ?? "";
    final cidadeEmpresa = empresa?.cidade ?? "";
    final cepEmpresa = empresa?.cep ?? "";
    final cnpjEmpresa = empresa?.cnpj ?? "";
    final telefoneEmpresa = empresa?.telefone ?? "";
    final emailEmpresa = empresa?.email ?? "";

    // ============================================================
    // ✅ DADOS UNIDADE
    // ============================================================

    final nomeUnidade = unidade?.nome ?? "Unidade não carregada";
    final enderecoUnidade = unidade?.endereco ?? "";
    final cidadeUnidade = unidade?.cidade ?? "";
    final cepUnidade = unidade?.cep ?? "";
    final cnpjUnidade = unidade?.cnpj ?? "";
    final telefoneUnidade = unidade?.telefone ?? "";
    final emailUnidade = unidade?.email ?? "";

    // ============================================================
    // ✅ LOGO EMPRESA
    // ============================================================

    pw.ImageProvider? logoEmpresaImage;

    if (empresa != null && empresa.logoUrl.isNotEmpty) {
      try {
        final logo = empresa.logoUrl.trim();

        if (logo.startsWith("http")) {
          logoEmpresaImage = await networkImage(logo);
        } else {
          final bytes = base64Decode(logo);
          logoEmpresaImage = pw.MemoryImage(bytes);
        }

        print("✅ Logo Empresa carregada");
      } catch (e) {
        print("⚠️ Erro Logo Empresa: $e");
        logoEmpresaImage = null;
      }
    }

    // ============================================================
    // ✅ LOGO UNIDADE
    // ============================================================

    pw.ImageProvider? logoUnidadeImage;

    if (unidade != null && unidade.logoUrl.isNotEmpty) {
      try {
        final logo = unidade.logoUrl.trim();

        if (logo.startsWith("http")) {
          logoUnidadeImage = await networkImage(logo);
        } else {
          final bytes = base64Decode(logo);
          logoUnidadeImage = pw.MemoryImage(bytes);
        }

        print("✅ Logo Unidade carregada");
      } catch (e) {
        print("⚠️ Erro Logo Unidade: $e");
        logoUnidadeImage = null;
      }
    }

    // ============================================================
    // ✅ IMAGENS DOS ITENS
    // ============================================================

    final List<pw.ImageProvider?> itemImages = [];

    for (var item in itens) {
      final url = (item['imagem'] ?? '').toString();

      if (url.isNotEmpty) {
        try {
          itemImages.add(await networkImage(url));
        } catch (_) {
          itemImages.add(null);
        }
      } else {
        itemImages.add(null);
      }
    }

    // ============================================================
    // ✅ RESPONSÁVEL
    // ============================================================

    final usuario = dadosSafe['usuario'] as Map<String, dynamic>?;

    final nomeUsuario = usuario?['nome'] ?? "Não informado";
    final emailUsuario = usuario?['email'] ?? "Não informado";

    // ============================================================
    // ✅ ASSINATURA
    // ============================================================

    pw.ImageProvider? assinaturaImage;
    final assinaturaUrl = (dadosSafe['assinaturaUrl'] ?? '').toString();

    if (assinaturaUrl.isNotEmpty) {
      try {
        assinaturaImage = await networkImage(assinaturaUrl);
      } catch (_) {
        assinaturaImage = null;
      }
    }

    // ============================================================
    // ✅ CRIAR PDF
    // ============================================================

    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(20),
        ),
        build: (pw.Context ctx) {
          return [
            // ============================================================
            // ✅ CABEÇALHO GERAL
            // ============================================================

            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(DateFormat("dd/MM/yyyy").format(DateTime.now())),
                pw.Text(
                  "RELATÓRIO CHECKLIST",
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),

            pw.Divider(),
            pw.Text(
              "Empresa",
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
              ),
            ),

            pw.SizedBox(height: 6),

            // ============================================================
            // ✅ HEADER EMPRESA
            // ============================================================
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.black, width: 1),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  if (logoEmpresaImage != null) pw.Image(logoEmpresaImage, width: 55, height: 55),
                  pw.SizedBox(width: 16),
                  pw.Expanded(
                    flex: 3,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          nomeEmpresa,
                          style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(enderecoEmpresa, style: const pw.TextStyle(fontSize: 8)),
                        pw.Row(
                          children: [
                            pw.Text(cidadeEmpresa, style: const pw.TextStyle(fontSize: 8)),
                            pw.SizedBox(width: 6),
                            pw.Text(cepEmpresa, style: const pw.TextStyle(fontSize: 8)),
                          ],
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text("CNPJ: $cnpjEmpresa", style: const pw.TextStyle(fontSize: 8)),
                      ],
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(telefoneEmpresa, style: const pw.TextStyle(fontSize: 9)),
                        pw.SizedBox(height: 20),
                        pw.Text(emailEmpresa, style: const pw.TextStyle(fontSize: 8)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 6),
            // ============================================================
// ✅ TÍTULO CLIENTE (UNIDADE)
// ============================================================

            pw.Text(
              "Cliente",
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
              ),
            ),

            pw.SizedBox(height: 6),

            // ============================================================
            // ✅ HEADER UNIDADE (NOVO)
            // ============================================================
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.black, width: 1),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  if (logoUnidadeImage != null) pw.Image(logoUnidadeImage, width: 55, height: 55),
                  pw.SizedBox(width: 16),
                  pw.Expanded(
                    flex: 3,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          nomeUnidade,
                          style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(enderecoUnidade, style: const pw.TextStyle(fontSize: 8)),
                        pw.Row(
                          children: [
                            pw.Text(cidadeUnidade, style: const pw.TextStyle(fontSize: 8)),
                            pw.SizedBox(width: 6),
                            pw.Text(cepUnidade, style: const pw.TextStyle(fontSize: 8)),
                          ],
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text("CNPJ: $cnpjUnidade", style: const pw.TextStyle(fontSize: 8)),
                      ],
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(telefoneUnidade, style: const pw.TextStyle(fontSize: 9)),
                        pw.SizedBox(height: 20),
                        pw.Text(emailUnidade, style: const pw.TextStyle(fontSize: 8)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            pw.SizedBox(height: 10),

            // ============================================================
            // ✅ EQUIPAMENTO
            // ============================================================

            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.black, width: 1),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text("Equipamento",
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                  pw.SizedBox(height: 6),
                  pw.Text("Tag: ${dadosSafe['tag']}"),
                  pw.Text("Tipo: ${equipamentoCompleto?['tipoEquipamento'] ?? '-'}"),
                  pw.Text("Marca: ${equipamentoCompleto?['marca'] ?? '-'}"),
                  pw.Text("Modelo: ${equipamentoCompleto?['modelo'] ?? '-'}"),
                ],
              ),
            ),

            pw.SizedBox(height: 20),

            // ============================================================
            // ✅ TABELA ITENS
            // ============================================================

            pw.Table.fromTextArray(
              headers: ["Item", "Status", "Comentário"],
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 9,
              ),
              cellStyle: const pw.TextStyle(fontSize: 8),
              data: itens.map((item) {
                return [
                  item["item"] ?? "",
                  item["status"] ?? "",
                  item["comentario"] ?? "-",
                ];
              }).toList(),
            ),

            pw.SizedBox(height: 20),

            // ============================================================
            // ✅ IMAGENS
            // ============================================================

            pw.Text("Registros Fotográficos",
                style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),

            for (int i = 0; i < itens.length; i++) ...[
              if (itemImages[i] != null)
                pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 14),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(itens[i]["item"] ?? "",
                          style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                      pw.SizedBox(height: 6),
                      pw.Center(
                        child: pw.Image(
                          itemImages[i]!,
                          fit: pw.BoxFit.contain,
                          height: 200,
                        ),
                      ),
                    ],
                  ),
                ),
            ],

            // ============================================================
            // ✅ FINALIZAÇÃO
            // ============================================================

            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.black, width: 1),
              ),
              child: pw.Text(
                "Checklist finalizado em: $dataFormatada",
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),

            // ============================================================
            // ✅ ASSINATURA
            // ============================================================

            if (assinaturaImage != null) ...[
              pw.SizedBox(height: 20),
              pw.Text("Assinatura do Responsável:",
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
              pw.SizedBox(height: 10),
              pw.Center(
                child: pw.Image(assinaturaImage, height: 90),
              ),
              pw.SizedBox(height: 12),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black, width: 1),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text("Responsável:",
                        style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 4),
                    pw.Text("Nome: $nomeUsuario"),
                    pw.Text("E-mail: $emailUsuario"),
                  ],
                ),
              ),
            ],
            // ============================================================
            // ✅ LINHAS DE ASSINATURA FINAL (EMPRESA / CLIENTE)
            // ============================================================

            pw.SizedBox(height: 50),

            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                // -------------------------------
                // EMPRESA
                // -------------------------------
                pw.Expanded(
                  child: pw.Column(
                    children: [
                      pw.Container(
                        width: double.infinity,
                        child: pw.Divider(thickness: 1),
                      ),
                      pw.SizedBox(height: 6),
                      pw.Text(
                        "Empresa",
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                pw.SizedBox(width: 40),

                // -------------------------------
                // CLIENTE
                // -------------------------------
                pw.Expanded(
                  child: pw.Column(
                    children: [
                      pw.Container(
                        width: double.infinity,
                        child: pw.Divider(thickness: 1),
                      ),
                      pw.SizedBox(height: 6),
                      pw.Text(
                        "Cliente",
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            pw.SizedBox(height: 10),
          ];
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
    final provider = Provider.of<EquipamentoFinalizado>(context);

    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final dados = provider.checklist;
    final itens = provider.itens;
    final equipamento = provider.equipamento;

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
                        "Relatório do Equipamento",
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
                        "Tag: ${dados?['tag']}",
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 6),

                      if (equipamento != null) ...[
                        Text(
                          "Tipo: ${equipamento['tipoEquipamento'] ?? '-'}",
                          style: TextStyle(color: isDark ? Colors.white70 : Colors.black87),
                        ),
                        Text(
                          "Marca: ${equipamento['marca'] ?? '-'}",
                          style: TextStyle(color: isDark ? Colors.white70 : Colors.black87),
                        ),
                        Text(
                          "Modelo: ${equipamento['modelo'] ?? '-'}",
                          style: TextStyle(color: isDark ? Colors.white70 : Colors.black87),
                        ),
                      ],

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
