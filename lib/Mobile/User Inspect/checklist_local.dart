import 'dart:io';
import 'dart:typed_data';

import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Mobile/User%20Inspect/final_equipamento.dart';
import 'package:checkutil/Mobile/User%20Inspect/final_local.dart';
import 'package:checkutil/New/models/checklist_item_model.dart';
import 'package:checkutil/New/models/occurrence_model.dart';
import 'package:checkutil/New/screens/success_screen.dart';
import 'package:checkutil/New/services/local_service.dart';
import 'package:checkutil/New/services/occurrence_service.dart';
import 'package:checkutil/New/widgets/animated_progress_bar.dart';
import 'package:checkutil/New/widgets/checklist_card.dart';
import 'package:checkutil/Test/screens/qr_scanner_confirm.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:signature/signature.dart';

class ChecklistLocalScreen extends StatefulWidget {
  final String unidade;
  final String nomeLocal;

  const ChecklistLocalScreen({
    super.key,
    required this.unidade,
    required this.nomeLocal,
  });

  @override
  State<ChecklistLocalScreen> createState() => _ChecklistLocalScreenState();
}

class _ChecklistLocalScreenState extends State<ChecklistLocalScreen> {
  final ChecklistLocalService _checklistService = ChecklistLocalService();
  final OccurrenceService _occurrenceService = OccurrenceService();

  List<ChecklistItemModel> _items = [];
  DateTime? _inicioChecklist;

  double _progress = 0.0;
  bool _isComplete = false;
  bool _isLoading = true;

  // ============================================================
  // INIT
  // ============================================================
  @override
  void initState() {
    super.initState();
    _loadData(widget.unidade, widget.nomeLocal);
  }

  // ============================================================
  // LOAD CHECKLIST
  // ============================================================
  Future<void> _loadData(String unidade, String nomeLocal) async {
    setState(() => _isLoading = true);

    final items = await _checklistService.getChecklistItems(unidade, nomeLocal);
    final progress = await _checklistService.getProgress(nomeLocal);
    final isComplete = await _checklistService.isComplete(nomeLocal);
    _inicioChecklist ??= DateTime.now();

    setState(() {
      _items = items;
      _progress = progress;
      _isComplete = isComplete;
      _isLoading = false;
    });
  }

  // ============================================================
  // STATUS CHANGE
  // ============================================================
  Future<void> _handleStatusChange(
    ChecklistItemModel item,
    ChecklistStatus status,
  ) async {
    if (status == ChecklistStatus.naoConforme) {
      // Atualiza visual antes do modal
      setState(() {
        final index = _items.indexWhere((i) => i.id == item.id);
        if (index != -1) {
          _items[index] = _items[index].copyWith(status: ChecklistStatus.naoConforme);
        }

        _progress = _items.where((i) => i.status != ChecklistStatus.none).length / _items.length;

        _isComplete = _progress >= 1.0;
      });

      await _showNonConformDialog(item);
    } else {
      await _checklistService.updateItemStatus(
        widget.nomeLocal,
        item.id,
        status,
      );

      setState(() {
        final index = _items.indexWhere((i) => i.id == item.id);
        if (index != -1) {
          _items[index] = _items[index].copyWith(status: status);
        }

        _progress = _items.where((i) => i.status != ChecklistStatus.none).length / _items.length;

        _isComplete = _progress >= 1.0;
      });
    }
  }

  // ============================================================
  // PICK IMAGE
  // ============================================================
  Future<dynamic> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.camera);

    if (pickedFile != null) {
      if (kIsWeb) {
        return await pickedFile.readAsBytes();
      } else {
        return File(pickedFile.path);
      }
    }
    return null;
  }

  // ============================================================
  // UPLOAD IMAGE
  // ============================================================
  Future<String?> _uploadImage(dynamic image, String imageName) async {
    try {
      final ref = FirebaseStorage.instance.ref("checklist_images/$imageName.jpg");

      if (kIsWeb) {
        await ref.putData(
          image as Uint8List,
          SettableMetadata(contentType: "image/jpeg"),
        );
      } else {
        await ref.putFile(image as File);
      }

      return await ref.getDownloadURL();
    } catch (e) {
      print("Erro upload imagem: $e");
      return null;
    }
  }

  // ============================================================
  // NÃO CONFORMIDADE MODAL
  // ============================================================
  Future<void> _showNonConformDialog(ChecklistItemModel item) async {
    final TextEditingController commentController = TextEditingController();
    dynamic selectedImage;
    bool isLoading = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? DarkModeColors.darkCard
                    : LightModeColors.lightCard,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Não Conformidade",
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: commentController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: "Descreva o problema...",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await _pickImage();
                        if (picked != null) {
                          setModalState(() => selectedImage = picked);
                        }
                      },
                      icon: const Icon(Icons.camera_alt),
                      label: const Text("Tirar Foto"),
                    ),
                    const SizedBox(height: 16),
                    if (selectedImage != null)
                      kIsWeb
                          ? Image.memory(selectedImage as Uint8List, height: 150, fit: BoxFit.cover)
                          : Image.file(selectedImage as File, height: 150, fit: BoxFit.cover),
                    if (isLoading) const Center(child: CircularProgressIndicator()),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      child: const Text("Confirmar"),
                      onPressed: () async {
                        final comment = commentController.text.trim();

                        if (comment.isEmpty || selectedImage == null) return;

                        setModalState(() => isLoading = true);

                        final url = await _uploadImage(
                          selectedImage,
                          "nao_conforme_${DateTime.now().millisecondsSinceEpoch}",
                        );

                        if (url == null) return;

                        await _checklistService.updateItemStatus(
                          widget.nomeLocal,
                          item.id,
                          ChecklistStatus.naoConforme,
                          comment: comment,
                          photoPath: url,
                        );

                        // Criar ocorrência
                        final now = DateTime.now();

                        final occurrence = OccurrenceModel(
                          id: now.millisecondsSinceEpoch.toString(),
                          ocorrencia: item.title,
                          observacoes: comment,
                          imageUrl: url,
                          nomeUsuario: FirebaseAuth.instance.currentUser?.email ?? "Usuário",
                          unidade: widget.unidade,
                          ocorrenciaEmEquipamento: false,
                          dataInicio: "${now.year}-${now.month}-${now.day}",
                          dataTermino: "${now.year}-${now.month}-${now.day}",
                          horaInicio: "${now.hour}:${now.minute}",
                          horaTermino: "${now.hour}:${now.minute}",
                          status: OccurrenceStatus.pendente,
                          assinatura: null,
                          statusEquipamento: null,
                        );

                        await _occurrenceService.createOccurrence(occurrence);

                        Navigator.pop(context);

                        await _loadData(widget.unidade, widget.nomeLocal);
                      },
                    )
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ============================================================
  // FINALIZAÇÃO + ASSINATURA
  // ============================================================
  Future<void> _finalizeChecklist(Uint8List? signatureData) async {
    final user = FirebaseAuth.instance.currentUser;

    if (_items.isEmpty || user == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      String? assinaturaUrl;

      // ============================================================
      // ✅ Upload da assinatura (igual Equipamento)
      // ============================================================
      if (signatureData != null) {
        final ref = FirebaseStorage.instance
            .ref('assinaturas/${DateTime.now().millisecondsSinceEpoch}.png');

        await ref.putData(
          signatureData,
          SettableMetadata(contentType: 'image/png'),
        );

        assinaturaUrl = await ref.getDownloadURL();
      }

      // ============================================================
      // ✅ Buscar usuário na coleção users (igual Equipamento)
      // ============================================================
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

      if (!userDoc.exists) {
        throw Exception("Usuário não encontrado no banco de dados.");
      }

      final empresaId = userDoc.data()?['empresaId'];

      if (empresaId == null || empresaId.isEmpty) {
        throw Exception("Este usuário não está vinculado a nenhuma empresa.");
      }

      final firestore = FirebaseFirestore.instance;
      final inicio = _inicioChecklist!;
      final termino = DateTime.now();

      // ============================================================
      // ✅ Montar checklist finalizado (igual estrutura Equipamento)
      // ============================================================
      final checklistFinalizado = {
        'unidade': widget.unidade,
        'nomeLocal': widget.nomeLocal,

        // 🔹 Itens do checklist
        'itens': _items.map((item) {
          return {
            'item': item.title,
            'descricao': item.description ?? '',
            'status': item.status.name,
            'comentario': item.comment ?? '',
            'imagem': item.photoPath ?? '',
          };
        }).toList(),

        // 🔹 Data finalização
        // 🔹 Datas e horários
        'dataInicio': Timestamp.fromDate(inicio),
        'dataFinalizacao': Timestamp.fromDate(termino),

        'horaInicio':
            '${inicio.hour.toString().padLeft(2, '0')}:${inicio.minute.toString().padLeft(2, '0')}',
        'horaFinalizacao':
            '${termino.hour.toString().padLeft(2, '0')}:${termino.minute.toString().padLeft(2, '0')}',

        // 🔹 Usuário igual Equipamento
        'usuario': {
          'nome': user.displayName ?? '',
          'email': user.email ?? '',
        },

        // 🔹 Assinatura
        'assinaturaUrl': assinaturaUrl,
      };

      // ============================================================
      // ✅ Salvar no Firestore (LOCAL)
      // ============================================================
      await firestore
          .collection("Empresas")
          .doc(empresaId)
          .collection("Locais_finalizados")
          .add(checklistFinalizado);

      setState(() {
        _isLoading = false;
      });

      // ============================================================
      // ✅ Navegar para tela final (igual Equipamento)
      // ============================================================
      if (context.mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const QrScannerConfirmPage()),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erro ao finalizar checklist: $e")),
      );
    }
  }

  Future<void> _showSignaturePad() async {
    final SignatureController controller = SignatureController(
      penStrokeWidth: 3,
      penColor: Colors.black,
    );

    final data = await showDialog<Uint8List>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          insetPadding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: 350, // altura fixa
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text("Assinatura",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                Expanded(
                  child: Signature(
                    controller: controller,
                    backgroundColor: Colors.grey[200]!,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(onPressed: controller.clear, child: const Text("Limpar")),
                    TextButton(
                      onPressed: () async {
                        if (controller.isNotEmpty) {
                          final signatureData = await controller.toPngBytes();
                          if (signatureData != null) {
                            Navigator.of(context, rootNavigator: true).pop(signatureData);
                          }
                        }
                      },
                      child: const Text("Confirmar"),
                    ),
                  ],
                )
              ],
            ),
          ),
        );
      },
    );

    if (data != null) {
      await _finalizeChecklist(data);
    }
  }

  // ============================================================
  // BUILD UI (IGUAL VEÍCULO)
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? [const Color(0xFF0F172A), const Color(0xFF1E293B)]
              : [const Color(0xFFF8FAFC), const Color(0xFFFFFFFF)],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: isDark ? DarkModeColors.darkCard : LightModeColors.lightCard,
          title: Text(
            "Local: ${widget.nomeLocal}",
            style: Theme.of(context).textTheme.titleLarge,
          ),
          elevation: 0,
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SafeArea(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDark ? DarkModeColors.darkCard : LightModeColors.lightCard,
                      ),
                      child: AnimatedProgressBar(progress: _progress),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(20),
                        itemCount: _items.length,
                        itemBuilder: (_, index) {
                          final item = _items[index];
                          return ChecklistCard(
                            item: item,
                            onStatusChanged: (status) => _handleStatusChange(item, status),
                          );
                        },
                      ),
                    ),
                    if (_isComplete)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark ? DarkModeColors.darkCard : LightModeColors.lightCard,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _showSignaturePad,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isDark
                                  ? DarkModeColors.darkSuccess
                                  : LightModeColors.lightSuccess,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 4,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.check_circle, color: Colors.white),
                                const SizedBox(width: 12),
                                Text(
                                  'Finalizar Checklist',
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                  ],
                ),
              ),
      ),
    );
  }
}
