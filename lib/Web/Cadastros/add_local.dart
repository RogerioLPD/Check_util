import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:checkutil/Mobile/Cadastros/pdf_helper_mobile.dart';
import 'package:checkutil/Services/checklist_global_provider.dart';
import 'package:checkutil/Services/equipamentos.dart';
import 'package:checkutil/Web/Cadastros/pdf_helper_web.dart';

import 'package:checkutil/Componentes/colors.dart';
import 'package:checkutil/Componentes/tipografia.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:provider/provider.dart';

import 'package:qr_flutter/qr_flutter.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:cloud_firestore/cloud_firestore.dart';

class CadastrarLocalScreen extends StatefulWidget {
  const CadastrarLocalScreen({super.key});

  @override
  State<CadastrarLocalScreen> createState() => _CadastrarLocalScreenState();
}

class _CadastrarLocalScreenState extends State<CadastrarLocalScreen> {
  final _formKey = GlobalKey<FormState>();

  // ✅ nomeLocal substitui tag
  final _nomeLocalController = TextEditingController();

  File? _imagem;
  String? _imagemBase64;

  final ImagePicker _picker = ImagePicker();

  String? unidadeSelecionada;
  String? _checklistSelecionado;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      Provider.of<ChecklistGlobalProvider>(context, listen: false).loadChecklists();
    });
  }

  // 📌 Selecionar imagem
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

  // ☁️ Upload imagem
  Future<String?> _uploadImage(File image) async {
    try {
      String imageName = DateTime.now().millisecondsSinceEpoch.toString();
      final storageRef = FirebaseStorage.instance.ref().child('locais_imagens').child(imageName);

      final uploadTask = await storageRef.putFile(image);
      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      print("Erro ao fazer upload da imagem: $e");
      return null;
    }
  }

  // ✅ SALVAR LOCAL
  Future<void> _salvarLocal() async {
    User? user = FirebaseAuth.instance.currentUser;

    String nomeLocal = _nomeLocalController.text.trim();
    final checklistId = _checklistSelecionado;

    String? unidade = Provider.of<UnidadeProvider>(context, listen: false).unidadeSelecionada;

    if (nomeLocal.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("O nome do local não pode estar vazio")),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    try {
      String? imagemUrl;

      // Upload imagem mobile
      if (_imagem != null) {
        imagemUrl = await _uploadImage(_imagem!);
      }

      // Upload imagem web
      if (_imagemBase64 != null) {
        final bytes = base64Decode(_imagemBase64!);

        String imageName = DateTime.now().millisecondsSinceEpoch.toString();

        final storageRef = FirebaseStorage.instance.ref().child('locais_imagens').child(imageName);

        final uploadTask = await storageRef.putData(bytes);
        imagemUrl = await uploadTask.ref.getDownloadURL();
      }

      if (user == null) throw Exception("Usuário não autenticado.");

      // Busca empresaId
      final userDoc = await FirebaseFirestore.instance.collection("users").doc(user.uid).get();

      if (!userDoc.exists) throw Exception("Usuário não encontrado.");

      final empresaId = userDoc.data()?["empresaId"];

      if (empresaId == null || empresaId.isEmpty) {
        throw Exception("Usuário não vinculado a empresa.");
      }

      // ❌ Verifica se nomeLocal já existe
      QuerySnapshot existingLocal = await FirebaseFirestore.instance
          .collection("Empresas")
          .doc(empresaId)
          .collection("Locais")
          .where("nomeLocal", isEqualTo: nomeLocal)
          .get();

      if (existingLocal.docs.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Já existe um local chamado $nomeLocal.")),
        );
        return;
      }

      // ✅ Busca checklist completo no provider
      final checklistProvider = Provider.of<ChecklistGlobalProvider>(context, listen: false);

      final selectedChecklist = checklistProvider.checklists.firstWhere(
        (c) => c.id == checklistId,
        orElse: () => throw Exception("Checklist não encontrado"),
      );

      final List<Map<String, dynamic>> itens = selectedChecklist.itens;

      // 🔥 Cria Local no Firestore
      final newDocRef = await FirebaseFirestore.instance
          .collection("Empresas")
          .doc(empresaId)
          .collection("Locais")
          .add({
        "unidade": unidade,
        "nomeLocal": nomeLocal,
        "checklist": itens,
        "imageUrl": imagemUrl,
        "createdAt": DateTime.now(),
      });

      // ✅ CRIAR DOCUMENTO GLOBAL
      await FirebaseFirestore.instance.collection("locais_publicos").doc(nomeLocal).set({
        "nomeLocal": nomeLocal,
        "unidade": unidade,
        "empresaId": empresaId,
        "localId": newDocRef.id,
        "imageUrl": imagemUrl ?? "",
        "createdAt": FieldValue.serverTimestamp(),
      });

      // 🔗 URL externa QR (corrigida)
      final String externalUrl =
          "https://util-check.web.app/#local?nomeLocal=${Uri.encodeComponent(nomeLocal)}";

      // Payload QR
      final Map<String, dynamic> qrPayload = {
        "url": externalUrl,
        "nomeLocal": nomeLocal,
        "unidade": unidade,
        "imageUrl": imagemUrl,
        "localId": newDocRef.id,
      };

      final String encodedQrData = jsonEncode(qrPayload);

      // Gera QR
      final qrValidation = QrValidator.validate(
        data: encodedQrData,
        version: QrVersions.auto,
        errorCorrectionLevel: QrErrorCorrectLevel.H,
      );

      if (qrValidation.status != QrValidationStatus.valid) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Erro ao gerar QR Code")),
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

      // Upload QR no Storage
      final storageRef =
          FirebaseStorage.instance.ref().child("qrcodes_locais").child("${newDocRef.id}.png");

      await storageRef.putData(bytes);
      final qrDownloadUrl = await storageRef.getDownloadURL();

      // Atualiza local
      await newDocRef.update({
        "qrCodeUrl": qrDownloadUrl,
        "deepLink": externalUrl,
        "qrPayload": qrPayload,
      });

      _limparFormulario();

      // 🎉 Popup sucesso
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text("Local cadastrado com sucesso!"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("QR Code gerado:"),
              const SizedBox(height: 12),
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(10),
                child: Image.memory(bytes, width: 200, height: 200),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () async => await _saveAsPdfLocal(encodedQrData),
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text("Salvar como PDF"),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: () async => await _printLocal(encodedQrData),
                icon: const Icon(Icons.print),
                label: const Text("Imprimir QR Code"),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Fechar"),
            ),
          ],
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erro ao cadastrar local: $e")),
      );
    }
  }

  // PDF Local
  Future<void> _saveAsPdfLocal(String qrData) async {
    final pdf = pw.Document();

    final qrImage = await QrPainter(
      data: qrData,
      version: QrVersions.auto,
      gapless: true,
    ).toImage(300);

    final byteData = await qrImage.toByteData(format: ImageByteFormat.png);
    if (byteData == null) return;

    final pngBytes = byteData.buffer.asUint8List();

    pdf.addPage(
      pw.Page(
        build: (_) => pw.Center(
          child: pw.Image(pw.MemoryImage(pngBytes)),
        ),
      ),
    );

    final pdfBytes = await pdf.save();

    if (kIsWeb) {
      await savePdfWeb(pdfBytes, "QRCode_Local");
    } else {
      await savePdfMobile(pdfBytes);
    }
  }

  Future<void> _printLocal(String qrData) async {
    final pdf = pw.Document();

    final qrImage = await QrPainter(
      data: qrData,
      version: QrVersions.auto,
      gapless: true,
    ).toImage(300);

    final byteData = await qrImage.toByteData(format: ImageByteFormat.png);
    if (byteData == null) return;

    final pngBytes = byteData.buffer.asUint8List();

    pdf.addPage(
      pw.Page(
        build: (_) => pw.Center(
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
    _nomeLocalController.clear();
    setState(() {
      _imagem = null;
      _imagemBase64 = null;
      _checklistSelecionado = null;
    });
  }

  // ================= UI IGUAL ==================

  @override
  Widget build(BuildContext context) {
    unidadeSelecionada =
        Provider.of<UnidadeProvider>(context).unidadeSelecionada ?? "Nenhuma Unidade Selecionada";

    final checklistProvider = Provider.of<ChecklistGlobalProvider>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: (!kIsWeb || MediaQuery.of(context).size.width < 600)
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.black),
                onPressed: () => Navigator.of(context).maybePop(),
              )
            : null,
        actions: [
          customElevatedButton(
            onPressed: _limparFormulario,
            label: "Cancelar",
            labelStyle: buttonTextStyle,
            icon: Icons.cancel,
            iconColor: const Color.fromARGB(255, 6, 41, 70),
            backgroundColor: const Color.fromARGB(193, 195, 204, 218),
          ),
          const SizedBox(width: 10),
          customElevatedButton(
            onPressed: _salvarLocal,
            label: "Salvar",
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
                child: isMobile ? _buildMobileForm() : _buildDesktopForm(checklistProvider),
              ),
            );
          },
        ),
      ),
    );
  }

  // Desktop Form igual
  Widget _buildDesktopForm(ChecklistGlobalProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(45, 20, 40, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Cadastrar Local", style: headTextStyle),
          const SizedBox(height: 40),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _buildImagePicker(),
              const SizedBox(width: 50),
              Expanded(child: _buildImageHintText()),
            ],
          ),
          const SizedBox(height: 40),
          Row(
            children: [
              Expanded(
                child: _buildLabeledField(
                  "Nome do Local",
                  _nomeLocalController,
                  "Ex: Quarto 201",
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: _buildChecklistDropdown(provider)),
            ],
          ),
          const SizedBox(height: 20),
          _buildUnidadeField(),
        ],
      ),
    );
  }

  Padding _buildMobileForm() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Cadastrar Local", style: headTextStyle),
          const SizedBox(height: 24),

          Center(child: _buildImagePicker()),
          const SizedBox(height: 16),

          _buildImageHintText(),
          const SizedBox(height: 24),

          _buildLabeledField(
            "Nome do Local",
            _nomeLocalController,
            "Ex: Sala 401",
          ),

          const SizedBox(height: 16),

          // ✅ ADICIONAR DROPDOWN AQUI
          _buildChecklistDropdown(
            Provider.of<ChecklistGlobalProvider>(context),
          ),

          const SizedBox(height: 16),

          _buildUnidadeField(),
        ],
      ),
    );
  }

  // Dropdown Checklist igual
  Widget _buildChecklistDropdown(ChecklistGlobalProvider provider) {
    final ids = provider.checklists.map((c) => c.id).toList();

    // ✅ Se o valor atual não existe mais, zera
    if (_checklistSelecionado != null && !ids.contains(_checklistSelecionado)) {
      _checklistSelecionado = null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Checklist", style: secondaryTextStyle),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: _checklistSelecionado,
          decoration: buildInputDecoration("Selecione o Checklist"),
          items: ids.map((id) {
            return DropdownMenuItem(
              value: id,
              child: Text(id),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _checklistSelecionado = value;
            });
          },
          validator: (value) => value == null ? "Selecione um checklist" : null,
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
          "Clique para selecionar a imagem do local",
          style: drawerStyle.copyWith(
            fontSize: 16,
            color: textButton,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          "A foto deve mostrar bem o ambiente",
          style: drawerStyle.copyWith(fontSize: 12, color: drawerTextColor),
        ),
      ],
    );
  }

  Widget _buildLabeledField(String title, TextEditingController controller, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: secondaryTextStyle),
        const SizedBox(height: 10),
        TextFormField(
          controller: controller,
          decoration: InputDecoration(
            labelText: label,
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
              return "Por favor insira $label";
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildUnidadeField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Unidade", style: secondaryTextStyle),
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
            unidadeSelecionada ?? "Nenhuma Unidade Selecionada",
            style: bodyTextStyle,
          ),
        ),
      ],
    );
  }
}
