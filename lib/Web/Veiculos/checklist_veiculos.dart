import 'dart:io';

import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/New/models/checklist_item_model.dart';
import 'package:checkutil/New/models/occurrence_model.dart';
import 'package:checkutil/New/screens/occurrences_screen.dart';
import 'package:checkutil/New/screens/success_screen.dart';
import 'package:checkutil/New/services/checklist_service.dart';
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

class ChecklistPlacaScreen extends StatefulWidget {
  final String placa;
  final String tipoVeiculo;
  final String unidade;
  const ChecklistPlacaScreen(
      {required this.placa, required this.unidade, required this.tipoVeiculo, super.key});

  @override
  State<ChecklistPlacaScreen> createState() => _ChecklistPlacaScreenState();
}

class _ChecklistPlacaScreenState extends State<ChecklistPlacaScreen> {
  final ChecklistService _checklistService = ChecklistService();
  final OccurrenceService _occurrenceService = OccurrenceService();
  List<Map<String, dynamic>> checklists = [];
  List<ChecklistItemModel> _items = [];
  double _progress = 0.0;
  bool _isComplete = false;
  bool _isLoading = true;
  bool showChecklist = false;
  bool showFinalizarButton = false;
  DateTime? _inicioChecklist;

  @override
  void initState() {
    super.initState();
    // TODO: Replace 'placa' with the actual value you want to use
    _loadData(widget.placa);
  }

  Future<void> _loadData(String placa) async {
    setState(() => _isLoading = true);

    final items = await _checklistService.getChecklistItems(placa);
    final progress = await _checklistService.getProgress();
    final isComplete = await _checklistService.isComplete();
    _inicioChecklist ??= DateTime.now();

    setState(() {
      _items = items;
      _progress = progress;
      _isComplete = isComplete;
      _isLoading = false;
    });
  }

  Future<void> _handleStatusChange(ChecklistItemModel item, ChecklistStatus status) async {
    if (status == ChecklistStatus.naoConforme) {
      // ✅ Atualiza o item localmente primeiro (para mudar a cor antes do modal abrir)
      setState(() {
        final index = _items.indexWhere((i) => i.id == item.id);
        if (index != -1) {
          _items[index] = _items[index].copyWith(status: ChecklistStatus.naoConforme);
        }
        _progress = _items.where((i) => i.status != ChecklistStatus.none).length / _items.length;
        _isComplete = _progress >= 1.0;
      });

      // 🔹 Depois abre o modal
      await _showNonConformDialog(item);
    } else {
      // ✅ Mantém comportamento normal para os outros botões
      await _checklistService.updateItemStatus(item.id, status);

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

  Future<dynamic> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.camera);

    if (pickedFile != null) {
      if (kIsWeb) {
        return await pickedFile.readAsBytes(); // retorna Uint8List
      } else {
        return File(pickedFile.path); // retorna File
      }
    }
    return null;
  }

  Future<void> _showNonConformDialog(ChecklistItemModel item) async {
    final TextEditingController commentController = TextEditingController();
    dynamic selectedImage; // File (mobile) ou Uint8List (web)
    bool isLoading = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? DarkModeColors.darkCard
                    : LightModeColors.lightCard,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[400],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    Text(
                      'Não Conformidade',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Adicione um comentário e uma foto obrigatoriamente',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                    ),
                    const SizedBox(height: 24),

                    // Campo de comentário
                    TextField(
                      controller: commentController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Descreva o problema...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Botão de captura de imagem
                    OutlinedButton.icon(
                      onPressed: () async {
                        final pickedImage = await _pickImage();
                        if (pickedImage != null) {
                          setState(() {
                            selectedImage = pickedImage;
                          });
                        }
                      },
                      icon: const Icon(
                        Icons.camera_alt,
                        size: 24,
                      ),
                      label: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 8.0), // espaço entre ícone e texto
                        child: Text(
                          'Tirar Foto',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            vertical: 16, horizontal: 20), // mais espaçamento interno
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        side: BorderSide(
                          color: Theme.of(context).colorScheme.primary.withOpacity(0.8),
                          width: 1.5,
                        ),
                        foregroundColor: Theme.of(context).colorScheme.primary,
                      ),
                    ),

                    if (selectedImage != null)
                      Container(
                        margin: const EdgeInsets.only(top: 12),
                        child: kIsWeb
                            ? Image.memory(selectedImage as Uint8List,
                                height: 150, fit: BoxFit.cover)
                            : Image.file(selectedImage as File, height: 150, fit: BoxFit.cover),
                      ),

                    if (isLoading)
                      const Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: Center(child: CircularProgressIndicator()),
                      ),

                    const SizedBox(height: 24),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Cancelar'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              final comment = commentController.text.trim();
                              if (comment.isEmpty || selectedImage == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Adicione comentário e imagem obrigatoriamente'),
                                  ),
                                );
                                return;
                              }

                              setState(() => isLoading = true);

                              // 🔹 Faz upload da imagem
                              final imageName =
                                  'nao_conforme_${DateTime.now().millisecondsSinceEpoch}';
                              final uploadedUrl = await _uploadImage(selectedImage, imageName);

                              if (uploadedUrl == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Erro ao enviar imagem'),
                                  ),
                                );
                                setState(() => isLoading = false);
                                return;
                              }

                              // 🔹 Atualiza o item no Firestore
                              await _checklistService.updateItemStatus(
                                item.id,
                                ChecklistStatus.naoConforme,
                                comment: comment,
                                photoPath: uploadedUrl,
                              );

                              // 🔹 Cria ocorrência
                              String formatDate(DateTime d) =>
                                  '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

                              String formatTime(DateTime d) =>
                                  '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

                              final now = DateTime.now();

// 🔹 Cria ocorrência CORRETA compatível com seu OccurrenceModel
                              final occurrence = OccurrenceModel(
                                id: DateTime.now().millisecondsSinceEpoch.toString(),
                                ocorrencia: item.title, // título do item
                                observacoes: comment, // comentário obrigatório
                                imageUrl: uploadedUrl, // URL da foto enviada
                                nomeUsuario: FirebaseAuth.instance.currentUser?.displayName ??
                                    FirebaseAuth.instance.currentUser?.email ??
                                    "Usuário",
                                unidade: widget.unidade, // unidade passada na tela
                                ocorrenciaEmEquipamento: false, // ajuste se necessário
                                dataInicio: formatDate(now),
                                dataTermino: formatDate(now),
                                horaInicio: formatTime(now),
                                horaTermino: formatTime(now),
                                status: OccurrenceStatus.pendente,
                                assinatura: null,
                                statusEquipamento: null,
                              );

// 🔹 Salva no Firestore
                              await _occurrenceService.createOccurrence(
                                occurrence,
                              );

                              // 🔹 Atualiza item localmente
                              setState(() {
                                final index = _items.indexWhere((i) => i.id == item.id);
                                if (index != -1) {
                                  _items[index] = _items[index].copyWith(
                                    status: ChecklistStatus.naoConforme,
                                    comment: comment,
                                    photoPath: uploadedUrl,
                                  );
                                }
                                _progress =
                                    _items.where((i) => i.status != ChecklistStatus.none).length /
                                        _items.length;
                                _isComplete = _progress >= 1.0;
                              });

                              if (context.mounted) Navigator.pop(context);
                            },
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              backgroundColor: Theme.of(context).colorScheme.secondary,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Confirmar'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<String?> _uploadImage(dynamic image, String imageName) async {
    try {
      final ref = FirebaseStorage.instance.ref('checklist_images/$imageName.jpg');

      if (kIsWeb) {
        // Web: usa Uint8List
        final metadata = SettableMetadata(contentType: 'image/jpeg');
        await ref.putData(image as Uint8List, metadata);
      } else {
        // Mobile: usa File
        await ref.putFile(image as File);
      }

      return await ref.getDownloadURL();
    } catch (e) {
      print('Erro ao fazer upload da imagem: $e');
      return null;
    }
  }

  bool allItemsCompleted(List<Map<String, dynamic>> items) {
    return items.every((item) =>
        item['status'] == 'conforme' ||
        item['status'] == 'naoConforme' ||
        item['status'] == 'inexistente');
  }

  Future<void> _finalizeChecklist(Uint8List? signatureData) async {
    final user = FirebaseAuth.instance.currentUser;

    // ✅ Usa os itens reais carregados
    if (_items.isEmpty || user == null) return;

    setState(() {
      _isLoading = true;
    });

    String? assinaturaUrl;
    if (signatureData != null) {
      final ref =
          FirebaseStorage.instance.ref('assinaturas/${DateTime.now().millisecondsSinceEpoch}.png');
      await ref.putData(signatureData, SettableMetadata(contentType: 'image/png'));
      assinaturaUrl = await ref.getDownloadURL();
    }

    final userDoc = await FirebaseFirestore.instance
        .collection('users') // ✔ colecao correta!
        .doc(user.uid)
        .get();

    if (!userDoc.exists) {
      throw Exception('Usuário não encontrado no banco de dados.');
    }
    final empresaId = userDoc.data()?['empresaId'];

    if (empresaId == null || empresaId.isEmpty) {
      throw Exception('Este usuário não está vinculado a nenhuma empresa.');
    }

    final firestore = FirebaseFirestore.instance;
    final inicio = _inicioChecklist!;
    final termino = DateTime.now();

    final checklistFinalizado = {
      'unidade': widget.unidade,
      'placa': widget.placa,
      'tipoVeiculo': widget.tipoVeiculo,
      'itens': _items
          .map((item) => {
                'item': item.title,
                'descricao': item.description ?? '',
                'status': item.status.name,
                'comentario': item.comment ?? '',
                'imagem': item.photoPath ?? '',
              })
          .toList(),
      // 🔹 Data finalização
      // 🔹 Datas e horários
      'dataInicio': Timestamp.fromDate(inicio),
      'dataFinalizacao': Timestamp.fromDate(termino),

      'horaInicio':
          '${inicio.hour.toString().padLeft(2, '0')}:${inicio.minute.toString().padLeft(2, '0')}',
      'horaFinalizacao':
          '${termino.hour.toString().padLeft(2, '0')}:${termino.minute.toString().padLeft(2, '0')}',
      'usuario': {
        'nome': user.displayName ?? '',
        'email': user.email ?? '',
      },
      'assinaturaUrl': assinaturaUrl,
    };

    try {
      await firestore
          .collection('Empresas')
          .doc(empresaId)
          .collection('Veiculos_finalizados')
          .add(checklistFinalizado);

      setState(() {
        _isLoading = false;
      });

      if (context.mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const QrScannerConfirmPage()),
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao finalizar checklist: $e')),
      );
    }
  }

  Future<void> _showSignaturePad() async {
    final SignatureController signatureController = SignatureController(
      penStrokeWidth: 3,
      penColor: Colors.black,
    );

    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Assinatura"),
          content: SizedBox(
            width: MediaQuery.of(context).size.width * 0.9, // Define largura proporcional
            height: 300, // Altura fixa para o widget Signature
            child: Signature(
              controller: signatureController,
              backgroundColor: Colors.grey[200]!,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                signatureController.clear();
              },
              child: const Text("Limpar"),
            ),
            TextButton(
              onPressed: () async {
                if (signatureController.isNotEmpty) {
                  Navigator.of(context).pop(signatureController);
                }
              },
              child: const Text("Confirmar"),
            ),
          ],
        );
      },
    ).then((result) async {
      if (result is SignatureController) {
        final Uint8List? data = await result.toPngBytes();
        if (data != null) {
          await _finalizeChecklist(data);
        }
      }
    });
  }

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
        backgroundColor: Colors.transparent, // ✅ Deixa o gradiente visível
        appBar: AppBar(
          backgroundColor: isDark ? DarkModeColors.darkCard : LightModeColors.lightCard,
          title: Text(
            'Veículo placa: ${widget.placa}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          // ✅ Transparente também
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
                        boxShadow: [
                          BoxShadow(
                            color: (isDark ? Colors.black : Colors.grey).withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, -2),
                          ),
                        ],
                      ),
                      child: AnimatedProgressBar(progress: _progress),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(20),
                        itemCount: _items.length,
                        itemBuilder: (context, index) {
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
                          boxShadow: [
                            BoxShadow(
                              color: (isDark ? Colors.black : Colors.grey).withOpacity(0.1),
                              blurRadius: 10,
                              offset: const Offset(0, -2),
                            ),
                          ],
                        ),
                        child: SafeArea(
                          child: SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () {
                                if (allItemsCompleted(checklists)) {
                                  _showSignaturePad();
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Finalize todos os itens do checklist.'),
                                    ),
                                  );
                                }
                              },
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
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
