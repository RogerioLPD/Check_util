import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AuditorPage extends StatefulWidget {
  final String? tag;

  const AuditorPage({super.key, this.tag});

  @override
  State<AuditorPage> createState() => _AuditorPageState();
}

class _AuditorPageState extends State<AuditorPage> {
  String realTag = "";
  bool loading = true;

  Map<String, dynamic>? equipamentoPublico;
  Map<String, dynamic>? ultimoChecklist;

  String? error;

  // ==========================================================
  // ✅ Extrair TAG da URL
  // ==========================================================
  void carregarTag() {
    realTag = widget.tag ?? "";

    if (realTag.isEmpty) {
      final uri = Uri.base;

      if (uri.queryParameters['tag'] != null) {
        realTag = uri.queryParameters['tag']!;
      } else if (uri.fragment.contains('?')) {
        final fragmentParams = Uri.splitQueryString(uri.fragment.split('?').last);
        realTag = fragmentParams['tag'] ?? "";
      }
    }
  }

  // ==========================================================
  // ✅ Buscar equipamento na coleção global
  // ==========================================================
  Future<void> buscarEquipamentoPublico() async {
    try {
      final doc =
          await FirebaseFirestore.instance.collection("equipamentos_publicos").doc(realTag).get();

      if (!doc.exists) {
        setState(() {
          error = "Equipamento não encontrado para TAG: $realTag";
          loading = false;
        });
        return;
      }

      equipamentoPublico = doc.data();

      print("✅ Equipamento público encontrado: $equipamentoPublico");

      await buscarUltimoChecklist();
    } catch (e) {
      setState(() {
        error = "Erro ao buscar equipamento público: $e";
        loading = false;
      });
    }
  }

  // ==========================================================
  // ✅ Buscar último checklist finalizado da empresa
  // ==========================================================
  Future<void> buscarUltimoChecklist() async {
    try {
      final empresaId = equipamentoPublico?["empresaId"];

      if (empresaId == null || empresaId.isEmpty) {
        setState(() {
          error = "empresaId não encontrado no equipamento público.";
          loading = false;
        });
        return;
      }

      final querySnapshot = await FirebaseFirestore.instance
          .collection("Empresas")
          .doc(empresaId)
          .collection("Checklist_finalizados")
          .where("tag", isEqualTo: realTag)
          .orderBy("dataFinalizacao", descending: true)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        setState(() {
          error = "Nenhum checklist encontrado para este equipamento.";
          loading = false;
        });
        return;
      }

      ultimoChecklist = querySnapshot.docs.first.data();

      print("✅ Último checklist encontrado: $ultimoChecklist");

      setState(() {
        loading = false;
      });

      // Abre automaticamente o popup
      Future.delayed(const Duration(milliseconds: 400), () {
        showChecklistDialog();
      });
    } catch (e) {
      setState(() {
        error = "Erro ao buscar checklist: $e";
        loading = false;
      });
    }
  }

  // ==========================================================
  // ✅ Popup Detalhes Checklist
  // ==========================================================
  void showChecklistDialog() {
    final Timestamp? dataFinalizacao = ultimoChecklist?["dataFinalizacao"];

    final Map<String, dynamic> usuario =
        Map<String, dynamic>.from(ultimoChecklist?["usuario"] ?? {});

    final nomeUsuario = usuario["nome"] ?? "N/A";

    final unidade = equipamentoPublico?["unidade"] ?? "N/A";
    final tipoEquipamento = equipamentoPublico?["tipoEquipamento"] ?? "N/A";

    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            "Última Inspeção Registrada",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF00BFAE),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInfoRow("TAG:", realTag, Icons.qr_code),
              _buildInfoRow("Unidade:", unidade, Icons.location_city),
              _buildInfoRow("Tipo:", tipoEquipamento, Icons.precision_manufacturing),
              _buildInfoRow(
                "Data:",
                dataFinalizacao != null ? formatTimestamp(dataFinalizacao) : "N/A",
                Icons.event,
              ),
              _buildInfoRow("Funcionário:", nomeUsuario, Icons.person_outline),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                "Fechar",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF00BFAE),
                ),
              ),
            )
          ],
        );
      },
    );
  }

  // ==========================================================
  // ✅ Linha de informação
  // ==========================================================
  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF00BFAE), size: 20),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.white70),
              overflow: TextOverflow.ellipsis,
            ),
          )
        ],
      ),
    );
  }

  // ==========================================================
  // ✅ Formatador Data
  // ==========================================================
  String formatTimestamp(Timestamp timestamp) {
    return DateFormat("dd/MM/yyyy - HH:mm").format(timestamp.toDate());
  }

  // ==========================================================
  // INIT
  // ==========================================================
  @override
  void initState() {
    super.initState();
    carregarTag();
    buscarEquipamentoPublico();
  }

  // ==========================================================
  // UI
  // ==========================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : error != null
              ? Center(
                  child: Text(
                    error!,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                )
              : SingleChildScrollView(
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          image: DecorationImage(
                            image: AssetImage(
                              "assets/images/Logo1.png",
                            ),
                            fit: BoxFit.cover,
                          ),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.black.withOpacity(0.80),
                                Colors.black.withOpacity(0.40),
                              ],
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                            ),
                          ),

                          // ✅ Responsivo: altura mínima + conteúdo flexível
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 50),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                return ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: MediaQuery.of(context).size.height * 0.45,
                                  ),

                                  // ✅ Scroll automático caso o texto fique grande
                                  child: SingleChildScrollView(
                                    physics: const BouncingScrollPhysics(),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: const [
                                        Text(
                                          "Check Util",
                                          style: TextStyle(
                                            fontSize: 38,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                            letterSpacing: 1.2,
                                          ),
                                        ),
                                        SizedBox(height: 12),
                                        Text(
                                          "Gestão Inteligente de Facilities\ncom QR Codes em Tempo Real",
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF00FFDD),
                                          ),
                                        ),
                                        SizedBox(height: 18),
                                        Text(
                                          "O Check Util é um sistema moderno de auditoria e gestão de ativos.\n\n"
                                          "Com ele, sua empresa digitaliza inspeções e controla facilities de forma simples e eficiente.\n\n"
                                          "📍 Monitoramento em tempo real\n"
                                          "✅ Redução de falhas operacionais\n"
                                          "🔍 Histórico completo de auditorias\n"
                                          "📲 Controle total através de QR Codes\n\n"
                                          "Transforme sua gestão em um processo rápido, seguro e inteligente.",
                                          style: TextStyle(
                                            fontSize: 15,
                                            height: 1.5,
                                            color: Colors.white70,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "${equipamentoPublico?["tipoEquipamento"] ?? "Equipamento"}: $realTag",
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextButton(
                        onPressed: () => showChecklistDialog(),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.all(16),
                          backgroundColor: const Color(0xFF00BFAE),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          "Ver Última Inspeção",
                          style: TextStyle(color: Colors.white, fontSize: 18),
                        ),
                      ),
                      const SizedBox(height: 60),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        color: Colors.grey[200],
                        child: const Column(
                          children: [
                            Text(
                              "© 2025 Check Util - Auditoria Pública",
                              style: TextStyle(fontSize: 14, color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
    );
  }
}
