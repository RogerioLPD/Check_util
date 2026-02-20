import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:checkutil/Mobile/Cadastros/pdf_helper_mobile.dart';
import 'package:checkutil/Services/veiculos_global_provider.dart';
import 'package:checkutil/Web/Cadastros/pdf_helper_web.dart';
import 'package:checkutil/Componentes/colors.dart';
import 'package:checkutil/Componentes/tipografia.dart';
import 'package:checkutil/Services/equipamentos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:cloud_firestore/cloud_firestore.dart';

class CadastrarVeiculoScreen extends StatefulWidget {
  const CadastrarVeiculoScreen({super.key});

  @override
  State<CadastrarVeiculoScreen> createState() => _CadastrarVeiculoScreenState();
}

class _CadastrarVeiculoScreenState extends State<CadastrarVeiculoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _placaController = TextEditingController();
  final _marcaController = TextEditingController();
  final _modeloController = TextEditingController();

  File? _imagem;
  String? _imagemBase64;
  String? _tipoVeiculoSelecionado;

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

    // Carrega os checklists globais
    Future.microtask(() {
      Provider.of<VeiculosGlobalProvider>(context, listen: false).loadChecklists();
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
      final storageRef = FirebaseStorage.instance.ref().child('veiculos_images').child(imageName);
      final uploadTask = await storageRef.putFile(image);
      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      print('Erro ao fazer upload da imagem: $e');
      return null;
    }
  }

  Future<void> _salvarEquipamento() async {
    User? user = FirebaseAuth.instance.currentUser;
    String placa = _placaController.text.trim();
    String tipoVeiculo = _tipoVeiculoSelecionado ?? '';
    final checklist = _checklistSelecionado;
    String? unidade = Provider.of<UnidadeProvider>(context, listen: false).unidadeSelecionada;

    if (unidade == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Nenhuma unidade selecionada.')));
      return;
    }

    if (placa.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('O número da Placa não pode estar vazio')),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    try {
      String? imagemUrl;

      // Upload da imagem caso exista (arquivo ou base64)
      if (_imagem != null) {
        imagemUrl = await _uploadImage(_imagem!);
      }

      if (_imagemBase64 != null) {
        final bytes = base64Decode(_imagemBase64!);
        String imageName = DateTime.now().millisecondsSinceEpoch.toString();
        final storageRef = FirebaseStorage.instance.ref().child('veiculos_images').child(imageName);

        final uploadTask = await storageRef.putData(bytes);
        imagemUrl = await uploadTask.ref.getDownloadURL();
      }

      if (checklist == null || checklist.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selecione um checklist.')),
        );
        return;
      }

      if (user == null) {
        throw Exception('Usuário não autenticado.');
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
      // Verifica duplicidade de placa
      QuerySnapshot existingPlaca = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Veiculos')
          .where('placa', isEqualTo: placa)
          .get();

      if (existingPlaca.docs.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Já existe uma Placa com o número $placa.')),
        );
        return;
      }

      // ✅ Busca checklist completo (com itens)
      final checklistProvider = Provider.of<VeiculosGlobalProvider>(context, listen: false);

// busca o checklist selecionado dentro do provider carregado
      final selectedChecklist = checklistProvider.checklists.firstWhere(
        (c) => c.id == checklist,
        orElse: () => throw Exception('Checklist não encontrado no Provider'),
      );

// transforma os itens do provider no formato esperado
      final List<Map<String, dynamic>> itens = selectedChecklist.itens;

      // 2. Buscar itens do checklist de acordo com tipo do veículo
      final veiculosRef =
          FirebaseFirestore.instance.collection('Empresas').doc(empresaId).collection('Veiculos');

      // Salvar o veículo e capturar referência do documento criado
      final newDocRef = await veiculosRef.add({
        'unidade': unidade,
        'placa': placa,
        'marca': _marcaController.text,
        'modelo': _modeloController.text,
        'tipoVeiculo': _tipoVeiculoSelecionado,
        'imageUrl': imagemUrl,
        'checklist': itens,
        'createdAt': DateTime.now(),
      });

      // Prepara deep link externo (caso escaneiem fora do app)
      final String externalUrl =
          'https://util-check.web.app/#veiculos?placa=$placa&unidade=${Uri.encodeComponent(
        unidade,
      )}&tipoVeiculo=${Uri.encodeComponent(tipoVeiculo)}';

      // ============================================================
      // ✅ CRIAR DOCUMENTO GLOBAL (veiculos_publicos)
      // ============================================================

      print("🌍 Criando índice público do veículo...");

      await FirebaseFirestore.instance
          .collection("veiculos_publicos")
          .doc(placa) // placa como ID global único
          .set({
        "placa": placa,
        "tipoVeiculo": tipoVeiculo,
        "unidade": unidade,
        "empresaId": empresaId,
        "veiculoId": newDocRef.id,
        "imageUrl": imagemUrl ?? "",
        "deepLink": externalUrl,
        "createdAt": FieldValue.serverTimestamp(),
      });

      print("✅ Veículo público criado em veiculos_publicos/$placa");

      // Monta payload JSON que será embutido no QR
      final Map<String, dynamic> qrPayload = {
        'url': externalUrl,
        'placa': placa,
        'tipoVeiculo': tipoVeiculo,
        'unidade': unidade,
        'imageUrl': imagemUrl,
        'veiculoId': newDocRef.id,
      };

      final String encodedQrData = jsonEncode(qrPayload);

      // Gera e valida QR
      final qrValidation = QrValidator.validate(
        data: encodedQrData,
        version: QrVersions.auto,
        errorCorrectionLevel: QrErrorCorrectLevel.H,
      );

      if (qrValidation.status != QrValidationStatus.valid) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Erro ao gerar QR Code.')));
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
      final Uint8List qrBytes = picData!.buffer.asUint8List();

      // Upload do QR para Firebase Storage
      final storageRef =
          FirebaseStorage.instance.ref().child('qrcodes_veiculos').child('${newDocRef.id}.png');

      await storageRef.putData(qrBytes);
      final qrDownloadUrl = await storageRef.getDownloadURL();

      // Atualiza documento do veículo com informações do QR
      await newDocRef.update({
        'qrCodeUrl': qrDownloadUrl,
        'deepLink': externalUrl,
        'qrPayload': qrPayload,
      });

      // Limpa formulário (usa sua função existente)
      _placaController.clear();
      _marcaController.clear();
      _modeloController.clear();
      setState(() {
        //unidadeSelecionada = null;
        _imagem = null;
        _imagemBase64 = null;
        _tipoVeiculoSelecionado = null;
      });

      // Exibe diálogo semelhante ao de Local/Equipamento com o QR gerado
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Veículo cadastrado com sucesso!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('QR Code gerado:'),
              const SizedBox(height: 12),
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(10),
                child: Image.memory(qrBytes, width: 200, height: 200),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () async => await _saveAsPdfVeiculo(encodedQrData),
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('Salvar como PDF'),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: () async => await _printVeiculo(encodedQrData),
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
        SnackBar(content: Text('Erro ao cadastrar veículo: $e')),
      );
    }
  }

  Future<void> _saveAsPdfVeiculo(String qrData) async {
    final placa = _placaController.text;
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
        build: (pw.Context context) {
          return pw.Center(
            child: pw.Column(
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                pw.Text(
                  'QR Code do Veículo placa: $placa',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  textAlign: pw.TextAlign.center,
                ),
                pw.SizedBox(height: 20),
                pw.Image(
                  pw.MemoryImage(pngBytes),
                  width: 300,
                  height: 300,
                ),
              ],
            ),
          );
        },
      ),
    );

    final pdfBytes = await pdf.save();

    if (kIsWeb) {
      await savePdfWeb(pdfBytes, "QRCode_Veiculo_$qrData");
    } else {
      await savePdfMobile(pdfBytes);
    }
  }

  Future<void> _printVeiculo(String qrData) async {
    final placa = _placaController.text;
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
        build: (pw.Context context) {
          return pw.Center(
            child: pw.Column(
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                pw.Text(
                  'QR Code do Veículo placa: $placa',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  textAlign: pw.TextAlign.center,
                ),
                pw.SizedBox(height: 20),
                pw.Image(
                  pw.MemoryImage(pngBytes),
                  width: 300,
                  height: 300,
                ),
              ],
            ),
          );
        },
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
    _placaController.clear();
    _marcaController.clear();
    _modeloController.clear();
    _tipoVeiculoSelecionado = null;

    setState(() {
      unidadeSelecionada = null;
      _imagem = null;
      _imagemBase64 = null;
      _tipoVeiculoSelecionado = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Obtém a unidadeSelecionada do Provider
    unidadeSelecionada =
        Provider.of<UnidadeProvider>(context).unidadeSelecionada ?? 'Nenhuma Unidade Selecionada';

    final checklistProvider = Provider.of<VeiculosGlobalProvider>(context);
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
            final bool isMobile = constraints.maxWidth <= 600;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(0, 4, 0, 0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: EdgeInsets.zero,
                      padding: EdgeInsets.zero,
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Color.fromARGB(255, 216, 216, 216), width: 1.0),
                          right: BorderSide(color: Color.fromARGB(255, 216, 216, 216), width: 1.0),
                        ),
                      ),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          isMobile ? 20 : 45,
                          20,
                          isMobile ? 20 : 40,
                          10,
                        ),
                        child: isMobile ? _buildMobileForm() : _buildDesktopForm(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDesktopForm() {
    final checklistProvider = Provider.of<VeiculosGlobalProvider>(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Cadastrar Veículo', style: headTextStyle),
        const SizedBox(height: 40),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            SizedBox(
              width: 110,
              child: GestureDetector(
                onTap: _selecionarImagem,
                child: Container(
                  width: 110,
                  height: 105,
                  decoration: BoxDecoration(
                    color: const Color.fromARGB(143, 55, 71, 79),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF37474F)),
                  ),
                  child: _imagem == null && _imagemBase64 == null
                      ? const Icon(Icons.camera_alt, size: 50)
                      : kIsWeb && _imagemBase64 != null
                          ? Image.memory(base64Decode(_imagemBase64!))
                          : Image.file(_imagem!),
                ),
              ),
            ),
            const SizedBox(width: 50),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Clique no botão ao lado para selecionar a imagem do veículo que deseja cadastrar',
                    style: drawerStyle.copyWith(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'A foto deve estar nítida',
                    style: drawerStyle.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 40),
        Text('Placa do Veículo', style: secondaryTextStyle),
        _buildTextField(_placaController, 'Placa'),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _buildChecklistDropdown(checklistProvider),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildTipoVeiculoDropdown(),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _buildUnidadeInfo(),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Marca do Veículo', style: secondaryTextStyle),
                  _buildTextField(_marcaController, 'Marca'),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Modelo e ano do Veículo', style: secondaryTextStyle),
                  _buildTextField(_modeloController, 'Modelo/ano'),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 50),
      ],
    );
  }

  Widget _buildMobileForm() {
    final checklistProvider = Provider.of<VeiculosGlobalProvider>(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Cadastrar Veículo', style: headTextStyle),
        const SizedBox(height: 20),
        Center(
          child: GestureDetector(
            onTap: _selecionarImagem,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                color: const Color.fromARGB(143, 55, 71, 79),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF37474F)),
              ),
              child: _imagem == null && _imagemBase64 == null
                  ? const Icon(Icons.camera_alt, size: 50)
                  : kIsWeb && _imagemBase64 != null
                      ? Image.memory(base64Decode(_imagemBase64!))
                      : Image.file(_imagem!),
            ),
          ),
        ),
        const SizedBox(height: 30),
        Text('Placa do Veículo', style: secondaryTextStyle),
        _buildTextField(_placaController, 'Placa'),
        const SizedBox(height: 16),
        _buildChecklistDropdown(checklistProvider),
        const SizedBox(height: 16),
        _buildTipoVeiculoDropdown(),
        const SizedBox(height: 16),
        _buildUnidadeInfo(),
        const SizedBox(height: 16),
        Text('Marca do Veículo', style: secondaryTextStyle),
        _buildTextField(_marcaController, 'Marca'),
        const SizedBox(height: 16),
        Text('Modelo e ano do Veículo', style: secondaryTextStyle),
        _buildTextField(_modeloController, 'Modelo/ano'),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildChecklistDropdown(VeiculosGlobalProvider provider) {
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

  Widget _buildTipoVeiculoDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Tipo do Veículo', style: secondaryTextStyle),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: _tipoVeiculoSelecionado,
          decoration: buildInputDecoration('Selecione o Tipo'),
          items: ['Carros', 'Van', 'MicroÔnibus', 'Ônibus', 'Caminhão']
              .map((t) => DropdownMenuItem(value: t, child: Text(t)))
              .toList(),
          onChanged: (v) => setState(() => _tipoVeiculoSelecionado = v),
          validator: (v) => v == null ? 'Selecione um tipo' : null,
        ),
      ],
    );
  }

  Widget _buildUnidadeInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Unidade', style: secondaryTextStyle),
        const SizedBox(height: 10),
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            border: Border.all(color: const Color.fromARGB(255, 216, 216, 216)),
            borderRadius: BorderRadius.circular(5),
          ),
          alignment: Alignment.centerLeft,
          child: Text(unidadeSelecionada ?? ''),
        ),
      ],
    );
  }

  Widget _buildTextField(TextEditingController controller, String label) {
    return Column(
      children: [
        const SizedBox(height: 10),
        TextFormField(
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
