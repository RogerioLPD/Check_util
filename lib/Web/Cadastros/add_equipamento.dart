import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:checkutil/Mobile/Cadastros/pdf_helper_mobile.dart';
import 'package:checkutil/Services/checklist_global_provider.dart';
import 'package:checkutil/Web/Cadastros/pdf_helper_web.dart';
import 'package:checkutil/Componentes/colors.dart';
import 'package:checkutil/Componentes/tipografia.dart';
import 'package:checkutil/Services/equipamentos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:cloud_firestore/cloud_firestore.dart';

class CadastrarEquipamentoScreen extends StatefulWidget {
  const CadastrarEquipamentoScreen({super.key});

  @override
  State<CadastrarEquipamentoScreen> createState() => _CadastrarEquipamentoScreenState();
}

class _CadastrarEquipamentoScreenState extends State<CadastrarEquipamentoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tagController = TextEditingController();
  final _marcaController = TextEditingController();
  final _modeloController = TextEditingController();
  final _tipoEquipamentoController = TextEditingController();

  File? _imagem;
  String? _imagemBase64;

  final ImagePicker _picker = ImagePicker();

  List unidades = [];
  List locais = [];
  String? unidadeSelecionada;
  String? localSelecionado;
  String? prioridadeSelecionada;
  String? _checklistSelecionado;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      Provider.of<ChecklistGlobalProvider>(context, listen: false).loadChecklists();
    });
  }

  void _onUnidadeChanged(String? newValue) {
    setState(() {
      unidadeSelecionada = newValue;
      locais.clear();
    });
  }

  Future<void> _selecionarImagem() async {
    final XFile? imagemSelecionada = await _picker.pickImage(source: ImageSource.gallery);
    if (imagemSelecionada != null) {
      if (kIsWeb) {
        final bytes = await imagemSelecionada.readAsBytes();
        setState(() {
          _imagemBase64 = base64Encode(bytes);
        });
      } else {
        setState(() {
          _imagem = File(imagemSelecionada.path);
        });
      }
    }
  }

  Future<String?> _uploadImage(File image) async {
    try {
      String imageName = DateTime.now().millisecondsSinceEpoch.toString();
      final storageRef = FirebaseStorage.instance.ref().child('checklist_images').child(imageName);
      final uploadTask = await storageRef.putFile(image);
      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      print('Erro ao fazer upload da imagem: $e');
      return null;
    }
  }

  Future<void> _salvarEquipamento() async {
    User? user = FirebaseAuth.instance.currentUser;
    String tag = _tagController.text.trim();
    final checklist = _checklistSelecionado;
    String tipoEquipamento = _tipoEquipamentoController.text.trim();

    String? unidade = Provider.of<UnidadeProvider>(context, listen: false).unidadeSelecionada;

    if (tag.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('O número da Tag não pode estar vazio')),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    try {
      String? imagemUrl;

      // =====================================================
      // ✅ Upload da imagem (Mobile/Web)
      // =====================================================
      if (_imagem != null) {
        imagemUrl = await _uploadImage(_imagem!);
      }

      if (_imagemBase64 != null) {
        final bytes = base64Decode(_imagemBase64!);

        String imageName = DateTime.now().millisecondsSinceEpoch.toString();

        final storageRef =
            FirebaseStorage.instance.ref().child('equipamentos_imagens').child(imageName);

        final uploadTask = await storageRef.putData(bytes);
        imagemUrl = await uploadTask.ref.getDownloadURL();
      }

      // =====================================================
      // ✅ Verifica usuário autenticado
      // =====================================================
      if (user == null) {
        throw Exception('Usuário não autenticado.');
      }

      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

      if (!userDoc.exists) {
        throw Exception('Usuário não encontrado no banco de dados.');
      }

      final empresaId = userDoc.data()?['empresaId'];

      if (empresaId == null || empresaId.isEmpty) {
        throw Exception('Este usuário não está vinculado a nenhuma empresa.');
      }

      // =====================================================
      // ❌ Verifica se TAG já existe dentro da empresa
      // =====================================================
      QuerySnapshot existingTag = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Equipamentos')
          .where('tag', isEqualTo: tag)
          .get();

      if (existingTag.docs.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Já existe uma Tag com o número $tag.')),
        );
        return;
      }

      // =====================================================
      // ✅ Checklist completo via Provider
      // =====================================================
      final checklistProvider = Provider.of<ChecklistGlobalProvider>(context, listen: false);

      final selectedChecklist = checklistProvider.checklists.firstWhere(
        (c) => c.id == checklist,
        orElse: () => throw Exception('Checklist não encontrado no Provider'),
      );

      final List<Map<String, dynamic>> itens = selectedChecklist.itens;

      // =====================================================
      // 🔥 Salva equipamento na empresa
      // =====================================================
      final newDocRef = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Equipamentos')
          .add({
        'unidade': unidade,
        'tag': tag,
        'checklist': itens,
        'marca': _marcaController.text,
        'modelo': _modeloController.text,
        'tipoEquipamento': tipoEquipamento,
        'imageUrl': imagemUrl,
        'createdAt': DateTime.now(),
      });

      // =====================================================
      // 🔗 URL pública para AuditorPage
      // =====================================================
      final String externalUrl =
          "https://util-check.web.app/#auditor?tag=${Uri.encodeComponent(tag)}";

      // =====================================================
      // ✅ Payload QR Code
      // =====================================================
      final Map<String, dynamic> qrPayload = {
        'url': externalUrl,
        'tag': tag,
        'tipoEquipamento': tipoEquipamento,
        'unidade': unidade,
        'imageUrl': imagemUrl,
        'equipamentoId': newDocRef.id,
      };

      final String encodedQrData = jsonEncode(qrPayload);

      // =====================================================
      // ✅ Validação QR
      // =====================================================
      final qrValidation = QrValidator.validate(
        data: encodedQrData,
        version: QrVersions.auto,
        errorCorrectionLevel: QrErrorCorrectLevel.H,
      );

      if (qrValidation.status != QrValidationStatus.valid) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erro ao gerar QR Code.')),
        );
        return;
      }

      final qrCode = qrValidation.qrCode!;
      final painter = QrPainter.withQr(
        qr: qrCode,
        color: const Color(0xFF000000),
        emptyColor: Colors.white,
        gapless: true,
      );

      final picData = await painter.toImageData(600, format: ImageByteFormat.png);

      final bytes = picData!.buffer.asUint8List();

      // =====================================================
      // ☁️ Upload QR Code no Storage
      // =====================================================
      final storageRef =
          FirebaseStorage.instance.ref().child('qrcodes_equipamentos').child('${newDocRef.id}.png');

      await storageRef.putData(bytes);
      final qrDownloadUrl = await storageRef.getDownloadURL();

      // =====================================================
      // ✅ Atualiza equipamento com QR Code
      // =====================================================
      await newDocRef.update({
        'qrCodeUrl': qrDownloadUrl,
        'deepLink': externalUrl,
        'qrPayload': qrPayload,
      });

      // =====================================================
      // 🌍 CRIA COLEÇÃO GLOBAL PARA AUDITOR SEM LOGIN
      // =====================================================
      await FirebaseFirestore.instance.collection("equipamentos_publicos").doc(tag).set({
        "tag": tag,
        "empresaId": empresaId,
        "equipamentoId": newDocRef.id,
        "unidade": unidade,
        "tipoEquipamento": tipoEquipamento,
        "imageUrl": imagemUrl,
        "deepLink": externalUrl,
        "qrCodeUrl": qrDownloadUrl,
        "createdAt": FieldValue.serverTimestamp(),
      });

      print("✅ Equipamento salvo e índice público criado!");

      // =====================================================
      // ✅ Limpa formulário
      // =====================================================
      _limparFormulario();

      // =====================================================
      // 🎉 Popup sucesso
      // =====================================================
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Equipamento cadastrado com sucesso!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('QR Code gerado:'),
              const SizedBox(height: 12),
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(10),
                child: Image.memory(bytes, width: 200, height: 200),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () async => await _saveAsPdfEquip(encodedQrData),
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('Salvar como PDF'),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: () async => await _printEquip(encodedQrData),
                icon: const Icon(Icons.print),
                label: const Text('Imprimir QR Code'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fechar'),
            ),
          ],
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao cadastrar equipamento: $e')),
      );
    }
  }

  Future<void> _saveAsPdfEquip(String qrData) async {
    final pdf = pw.Document();

    final qrImage = await QrPainter(
      data: qrData,
      version: QrVersions.auto,
      gapless: true,
    ).toImage(300);

    final ByteData? byteData = await qrImage.toByteData(format: ImageByteFormat.png);
    if (byteData == null) return;

    final Uint8List pngBytes = byteData.buffer.asUint8List();

    pdf.addPage(
      pw.Page(
        build: (pw.Context context) => pw.Center(
          child: pw.Image(pw.MemoryImage(pngBytes)),
        ),
      ),
    );

    final pdfBytes = await pdf.save();

    if (kIsWeb) {
      await savePdfWeb(pdfBytes, "QRCode_Equipamento");
    } else {
      await savePdfMobile(pdfBytes);
    }
  }

  Future<void> _printEquip(String qrData) async {
    final pdf = pw.Document();

    final qrImage = await QrPainter(
      data: qrData,
      version: QrVersions.auto,
      gapless: true,
    ).toImage(300);

    final ByteData? byteData = await qrImage.toByteData(format: ImageByteFormat.png);
    if (byteData == null) return;

    final Uint8List pngBytes = byteData.buffer.asUint8List();

    pdf.addPage(
      pw.Page(
        build: (pw.Context context) => pw.Center(
          child: pw.Image(pw.MemoryImage(pngBytes)),
        ),
      ),
    );

    final pdfBytes = await pdf.save();

    if (kIsWeb) {
      await printQrCodeWeb(pdfBytes);
    } else {
      await printQrCodeMobile(pdfBytes);
    }
  }

  void _limparFormulario() {
    _tagController.clear();
    _marcaController.clear();
    _modeloController.clear();
    _tipoEquipamentoController.clear();
    setState(() {
      unidadeSelecionada = null;
      _imagem = null;
      _imagemBase64 = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Obtém a unidadeSelecionada do Provider
    unidadeSelecionada =
        Provider.of<UnidadeProvider>(context).unidadeSelecionada ?? 'Nenhuma Unidade Selecionada';

    final checklistProvider = Provider.of<ChecklistGlobalProvider>(context);
    debugPrint('checklists count: ${checklistProvider.checklists.length}');

    // Chama _fetchLocais() sempre que a unidadeSelecionada mudar

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: (!kIsWeb || MediaQuery.of(context).size.width < 600)
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () {
                  Navigator.of(context).maybePop();
                },
              )
            : null,
        title: const Text(
          '',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        actions: [
          customElevatedButton(
            onPressed: _limparFormulario,
            label: 'Cancelar',
            labelStyle: buttonTextStyle,
            icon: Icons.cancel,
            iconColor: const Color.fromARGB(255, 6, 41, 70),
            backgroundColor: const Color.fromARGB(193, 195, 204, 218),
          ),
          const SizedBox(width: 10),
          customElevatedButton(
            onPressed: _salvarEquipamento,
            label: 'Salvar',
            labelStyle: buttonTextStyle,
            icon: Icons.check,
            iconColor: const Color.fromARGB(255, 6, 41, 70),
            backgroundColor: backgroundButton,
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isMobile = constraints.maxWidth < 600 || !kIsWeb;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(0, 4, 0, 0),
              child: Form(
                key: _formKey,
                child: isMobile ? _buildMobileForm() : _buildDesktopForm(),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDesktopForm() {
    final checklistProvider = Provider.of<ChecklistGlobalProvider>(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: Color.fromARGB(255, 216, 216, 216), width: 1),
              right: BorderSide(color: Color.fromARGB(255, 216, 216, 216), width: 1),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(45, 20, 40, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cadastrar Equipamento', style: headTextStyle),
                const SizedBox(height: 40),

                /// IMAGEM + TEXTO
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _buildImagePicker(),
                    const SizedBox(width: 50),
                    Expanded(child: _buildImageHintText()),
                  ],
                ),

                const SizedBox(height: 40),

                /// TAG + TIPO
                Row(
                  children: [
                    Expanded(
                        child: _buildLabeledField(
                            'Identificação do equipamento', _tagController, 'Tag')),
                    const SizedBox(width: 10),
                    Expanded(
                        child: _buildLabeledField('Tipo do equipamento', _tipoEquipamentoController,
                            'Tipo de Equipamento')),
                  ],
                ),

                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(child: _buildUnidadeField()),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildChecklistDropdown(checklistProvider),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                /// MARCA + MODELO
                Row(
                  children: [
                    Expanded(
                        child:
                            _buildLabeledField('Marca do equipamento', _marcaController, 'Marca')),
                    const SizedBox(width: 10),
                    Expanded(
                        child: _buildLabeledField(
                            'Modelo do equipamento', _modeloController, 'Modelo')),
                  ],
                ),

                const SizedBox(height: 50),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileForm() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Cadastrar Equipamento', style: headTextStyle),
          const SizedBox(height: 24),
          Center(child: _buildImagePicker()),
          const SizedBox(height: 16),
          _buildImageHintText(),
          const SizedBox(height: 24),
          _buildLabeledField('Identificação do equipamento', _tagController, 'Tag'),
          const SizedBox(height: 16),
          _buildLabeledField(
              'Tipo do equipamento', _tipoEquipamentoController, 'Tipo de Equipamento'),
          const SizedBox(height: 16),
          _buildUnidadeField(),
          const SizedBox(height: 16),
          _buildLabeledField('Marca do equipamento', _marcaController, 'Marca'),
          const SizedBox(height: 16),
          _buildLabeledField('Modelo do equipamento', _modeloController, 'Modelo'),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildChecklistDropdown(ChecklistGlobalProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Checklist', style: secondaryTextStyle),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: _checklistSelecionado,
          decoration: buildInputDecoration('Selecione o Checklist'),
          items: provider.checklists.map((c) {
            return DropdownMenuItem(value: c.id, child: Text(c.id));
          }).toList(),
          onChanged: (v) => setState(() => _checklistSelecionado = v),
          validator: (v) => v == null ? 'Selecione um checklist' : null,
        ),
      ],
    );
  }

  Widget _buildImagePicker() {
    return SizedBox(
      width: 110,
      child: GestureDetector(
        onTap: _selecionarImagem,
        child: Container(
          height: 105,
          decoration: BoxDecoration(
            color: const Color.fromARGB(143, 55, 71, 79),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF37474F)),
          ),
          child: _imagem == null && _imagemBase64 == null
              ? const Icon(Icons.camera_alt, color: Color(0xFF37474F), size: 50)
              : (kIsWeb && _imagemBase64 != null)
                  ? Image.memory(base64Decode(_imagemBase64!), fit: BoxFit.cover)
                  : Image.file(_imagem!, fit: BoxFit.cover),
        ),
      ),
    );
  }

  Widget _buildImageHintText() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Clique no botão para selecionar a imagem do equipamento',
          style: drawerStyle.copyWith(
            fontSize: 16,
            color: textButton,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'A foto deve estar nítida e enquadrar o equipamento inteiro',
          style: drawerStyle.copyWith(fontSize: 12, color: drawerTextColor),
        ),
      ],
    );
  }

  Widget _buildLabeledField(
    String title,
    TextEditingController controller,
    String label,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: secondaryTextStyle),
        _buildTextField(controller, label),
      ],
    );
  }

  Widget _buildUnidadeField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Unidade', style: secondaryTextStyle),
        const SizedBox(height: 10),
        Container(
          height: 48,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            border: Border.all(color: const Color.fromARGB(255, 216, 216, 216)),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            unidadeSelecionada ?? 'Nenhuma Unidade Selecionada',
            style: bodyTextStyle,
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(TextEditingController controller, String label) {
    return Column(
      children: [
        const SizedBox(height: 10),
        TextFormField(
          style: const TextStyle(
            color: Colors.black, // cor do texto inserido
          ),
          controller: controller,
          decoration: InputDecoration(
            labelText: label,
            labelStyle: bodyTextStyle,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(5),
              borderSide:
                  const BorderSide(color: Color.fromARGB(255, 216, 216, 216)), // Cor correta
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(5),
              borderSide: const BorderSide(color: Color(0xFF37474F), width: 2), // Cor ao focar
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Por favor, insira $label.';
            }
            return null;
          },
        ),
      ],
    );
  }
}

Widget buildTextField(String label) {
  return Column(
    children: [
      const SizedBox(height: 10),
      TextFormField(
        style: const TextStyle(
          color: Colors.black, // cor do texto inserido
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: bodyTextStyle,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5),
            borderSide: const BorderSide(color: Color(0xFF37474F)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5),
            borderSide: const BorderSide(color: Color.fromARGB(255, 216, 216, 216)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5),
            borderSide: const BorderSide(color: Color(0xFF37474F), width: 2),
          ),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Por favor, insira $label.';
          }
          return null;
        },
      ),
    ],
  );
}
