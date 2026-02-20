import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AuditorVeiculosPage extends StatefulWidget {
  final String? placa;

  const AuditorVeiculosPage({
    super.key,
    this.placa,
  });

  @override
  State<AuditorVeiculosPage> createState() => _AuditorVeiculosPageState();
}

class _AuditorVeiculosPageState extends State<AuditorVeiculosPage> {
  bool loading = true;
  String? errorMessage;
  String realPlaca = "";

  Map<String, dynamic>? veiculoData;
  Map<String, dynamic>? ultimaInspecao;

  @override
  void initState() {
    super.initState();
    carregarPlaca();
    _carregarDados();
  }

  // ==========================================================
  // ✅ Extrair TAG da URL
  // ==========================================================
  void carregarPlaca() {
    realPlaca = widget.placa ?? "";

    if (realPlaca.isEmpty) {
      final uri = Uri.base;

      if (uri.queryParameters['placa'] != null) {
        realPlaca = uri.queryParameters['placa']!;
      } else if (uri.fragment.contains('?')) {
        final fragmentParams = Uri.splitQueryString(uri.fragment.split('?').last);
        realPlaca = fragmentParams['placa'] ?? "";
      }
    }
  }

  // ============================================================
  // ✅ CARREGAR DADOS PELO ÍNDICE GLOBAL
  // ============================================================
  Future<void> _carregarDados() async {
    try {
      setState(() {
        loading = true;
        errorMessage = null;
      });

      // 1. Buscar veículo público
      final publicDoc =
          await FirebaseFirestore.instance.collection("veiculos_publicos").doc(realPlaca).get();

      if (!publicDoc.exists) {
        throw Exception("Veículo não encontrado no índice público.");
      }

      final publicData = publicDoc.data()!;
      final empresaId = publicData["empresaId"];
      final veiculoId = publicData["veiculoId"];

      if (empresaId == null || veiculoId == null) {
        throw Exception("Dados incompletos no índice público.");
      }

      // 2. Buscar veículo completo dentro da empresa
      final veiculoDoc = await FirebaseFirestore.instance
          .collection("Empresas")
          .doc(empresaId)
          .collection("Veiculos")
          .doc(veiculoId)
          .get();

      if (!veiculoDoc.exists) {
        throw Exception("Veículo não encontrado dentro da empresa.");
      }

      veiculoData = veiculoDoc.data();

      // 3. Buscar última inspeção finalizada
      final inspecaoQuery = await FirebaseFirestore.instance
          .collection("Empresas")
          .doc(empresaId)
          .collection("Veiculos_finalizados")
          .where("placa", isEqualTo: realPlaca)
          .orderBy("dataFinalizacao", descending: true)
          .limit(1)
          .get();

      if (inspecaoQuery.docs.isNotEmpty) {
        ultimaInspecao = inspecaoQuery.docs.first.data();
      }

      setState(() {
        loading = false;
      });
    } catch (e) {
      print("❌ ERRO COMPLETO:");

      if (e is FirebaseException) {
        print("Código: ${e.code}");
        print("Mensagem: ${e.message}");
      }

      print("Erro bruto: $e");

      setState(() {
        errorMessage = e.toString();
        loading = false;
      });
    }
  }

  // ============================================================
  // ✅ FORMATAR DATA
  // ============================================================
  String formatTimestamp(Timestamp timestamp) {
    return DateFormat("dd/MM/yyyy - HH:mm").format(timestamp.toDate());
  }

  // ============================================================
  // ✅ POPUP ÚLTIMA INSPEÇÃO
  // ============================================================
  void showInspecaoDialog() {
    final Timestamp? dataFinalizacao = ultimaInspecao?["dataFinalizacao"];

    final Map<String, dynamic> usuario =
        Map<String, dynamic>.from(ultimaInspecao?["usuario"] ?? {});

    final nomeUsuario = usuario["nome"] ?? "N/A";

    final tipoVeiculo = veiculoData?["tipoVeiculo"] ?? "N/A";
    final unidade = veiculoData?["unidade"] ?? "N/A";

    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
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
              _buildInfoRow("Placa:", realPlaca, Icons.directions_car),
              _buildInfoRow("Tipo:", tipoVeiculo, Icons.local_shipping),
              _buildInfoRow("Unidade:", unidade, Icons.location_city),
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

  // ============================================================
  // ✅ LINHA DE INFORMAÇÃO
  // ============================================================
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
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ✅ UI PRINCIPAL (IGUAL AuditorPage)
  // ============================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(
                  child: Text(
                    errorMessage!,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              : SingleChildScrollView(
                  child: Column(
                    children: [
                      // ✅ Banner igual AuditorPage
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
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 40,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  "Check Util",
                                  style: TextStyle(
                                    fontSize: 38,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(height: 12),
                                Text(
                                  "Auditoria Inteligente de Veículos\ncom QR Codes em Tempo Real",
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF00FFDD),
                                  ),
                                ),
                                SizedBox(height: 18),
                                Text(
                                  "O Check Util permite auditorias digitais completas para veículos e ativos.\n\n"
                                  "📍 Monitoramento em tempo real\n"
                                  "✅ Redução de falhas operacionais\n"
                                  "🔍 Histórico completo de inspeções\n"
                                  "📲 Controle total via QR Codes\n\n"
                                  "Gestão simples, rápida e inteligente.",
                                  style: TextStyle(
                                    fontSize: 15,
                                    height: 1.5,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 15),

                      // ✅ Info igual AuditorPage
                      Text(
                        "${veiculoData?["tipoVeiculo"] ?? "Veículo"} Placa: $realPlaca",
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 20),

                      // ✅ Botão igual AuditorPage
                      TextButton(
                        onPressed: () => showInspecaoDialog(),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.all(16),
                          backgroundColor: const Color(0xFF00BFAE),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          "Ver Última Inspeção",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                          ),
                        ),
                      ),

                      const SizedBox(height: 60),
                    ],
                  ),
                ),
      // ✅ Footer igual AuditorPage
      bottomNavigationBar: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        color: Colors.grey[200],
        child: const Column(
          children: [
            Text(
              "© 2025 Check Util - Auditoria Pública",
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
