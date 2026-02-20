import 'dart:convert';
import 'dart:io';

import 'package:checkutil/Componentes/colors.dart';
import 'package:checkutil/Componentes/tipografia.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CadastrarUnidadeScreen extends StatefulWidget {
  const CadastrarUnidadeScreen({super.key});

  @override
  State<CadastrarUnidadeScreen> createState() => _CadastrarUnidadeScreenState();
}

class _CadastrarUnidadeScreenState extends State<CadastrarUnidadeScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _nomeController = TextEditingController();
  final _enderecoController = TextEditingController();
  final _cepController = TextEditingController();
  final _telefoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _cnpjController = TextEditingController();

  // Estado e cidade
  List estados = [];
  List cidades = [];
  String? estadoSelecionado;
  String? cidadeSelecionada;

  // Logo
  File? _imagem;
  String? _imagemBase64;
  String? _logoUrl;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _fetchEstados();
  }

  // ================================
  // BUSCAR ESTADOS E CIDADES
  // ================================

  Future<void> _fetchEstados() async {
    final response = await http.get(
      Uri.parse("https://servicodados.ibge.gov.br/api/v1/localidades/estados"),
    );

    if (response.statusCode == 200) {
      setState(() {
        estados = json.decode(response.body);
      });
    }
  }

  Future<void> _fetchCidades(String uf) async {
    final response = await http.get(
      Uri.parse("https://servicodados.ibge.gov.br/api/v1/localidades/estados/$uf/municipios"),
    );

    if (response.statusCode == 200) {
      setState(() {
        cidades = json.decode(response.body);
      });
    }
  }

  // ================================
  // SELECIONAR LOGO
  // ================================

  Future<void> _selecionarImagem() async {
    final XFile? imagemSelecionada = await _picker.pickImage(source: ImageSource.gallery);

    if (imagemSelecionada != null) {
      if (kIsWeb) {
        final bytes = await imagemSelecionada.readAsBytes();
        setState(() {
          _imagemBase64 = base64Encode(bytes);
          _imagem = null;
        });
      } else {
        setState(() {
          _imagem = File(imagemSelecionada.path);
          _imagemBase64 = null;
        });
      }
    }
  }

  // ================================
  // UPLOAD STORAGE (MOBILE)
  // ================================

  Future<String?> _uploadImage(File image) async {
    try {
      String imageName = DateTime.now().millisecondsSinceEpoch.toString();

      final storageRef = FirebaseStorage.instance.ref().child("logos_unidades/$imageName");

      final uploadTask = await storageRef.putFile(image);

      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      print("Erro upload logo: $e");
      return null;
    }
  }

  // ================================
  // SALVAR UNIDADE COMPLETA
  // ================================

  Future<void> _salvarUnidade() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception("Usuário não autenticado.");
      }

      // Buscar empresaId do usuário logado
      final userDoc = await FirebaseFirestore.instance.collection("users").doc(user.uid).get();

      final empresaId = userDoc.data()?["empresaId"];

      if (empresaId == null || empresaId.isEmpty) {
        throw Exception("Usuário não vinculado a empresa.");
      }

      // ================================
      // LOGO FINAL
      // ================================
      if (!kIsWeb && _imagem != null) {
        _logoUrl = await _uploadImage(_imagem!);
      }

      if (kIsWeb && _imagemBase64 != null) {
        _logoUrl = _imagemBase64;
      }

      // ================================
      // SALVAR NO FIRESTORE
      // ================================
      await FirebaseFirestore.instance
          .collection("Empresas")
          .doc(empresaId)
          .collection("Unidades")
          .add({
        "nome": _nomeController.text.trim(),
        "endereco": _enderecoController.text.trim(),
        "cep": _cepController.text.trim(),
        'cnpj': _cnpjController.text,
        "estado": estadoSelecionado,
        "cidade": cidadeSelecionada,
        "telefone": _telefoneController.text.trim(),
        "email": _emailController.text.trim(),

        // Logo
        "logoUrl": _logoUrl,

        // Metadados
        "criadoPor": user.uid,
        "dataCriacao": Timestamp.now(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Unidade cadastrada com sucesso!")),
      );

      _clearForm();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erro ao cadastrar unidade: $e")),
      );
    }
  }

  // ================================
  // LIMPAR FORM
  // ================================

  void _clearForm() {
    _nomeController.clear();
    _enderecoController.clear();
    _cepController.clear();
    _telefoneController.clear();
    _emailController.clear();
    _cnpjController.clear();

    setState(() {
      estadoSelecionado = null;
      cidadeSelecionada = null;
      cidades = [];
      _imagem = null;
      _imagemBase64 = null;
      _logoUrl = null;
    });
  }

  // ================================
  // UI
  // ================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          customElevatedButton(
            onPressed: _clearForm,
            label: "Cancelar",
            labelStyle: buttonTextStyle,
            icon: Icons.cancel,
            iconColor: const Color.fromARGB(255, 6, 41, 70),
            backgroundColor: const Color.fromARGB(193, 195, 204, 218),
          ),
          const SizedBox(width: 10),
          customElevatedButton(
            onPressed: _salvarUnidade,
            label: "Salvar",
            labelStyle: buttonTextStyle,
            icon: Icons.check,
            iconColor: const Color.fromARGB(255, 6, 41, 70),
            backgroundColor: backgroundButton,
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(45, 20, 40, 20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Cadastrar Unidade", style: headTextStyle),
              const SizedBox(height: 30),

              _buildTextField(_nomeController, "Nome da Unidade"),
              _buildTextField(_cnpjController, "CNPJ"),
              _buildTextField(_enderecoController, "Endereço"),
              _buildTextField(_cepController, "CEP"),
              _buildTextField(_telefoneController, "Telefone"),
              _buildTextField(_emailController, "E-mail"),

              const SizedBox(height: 16),

              // Estado
              DropdownButtonFormField<String>(
                value: estadoSelecionado,
                decoration: buildInputDecoration("Estado"),
                items: estados.map<DropdownMenuItem<String>>((estado) {
                  return DropdownMenuItem<String>(
                    value: estado["sigla"],
                    child: Text(estado["nome"]),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    estadoSelecionado = value;
                    cidadeSelecionada = null;
                    cidades = [];
                  });
                  if (value != null) _fetchCidades(value);
                },
                validator: (value) => value == null ? "Selecione um estado." : null,
              ),

              const SizedBox(height: 16),

              // Cidade
              DropdownButtonFormField<String>(
                value: cidadeSelecionada,
                decoration: buildInputDecoration("Cidade"),
                items: cidades.map<DropdownMenuItem<String>>((cidade) {
                  return DropdownMenuItem<String>(
                    value: cidade["nome"],
                    child: Text(cidade["nome"]),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    cidadeSelecionada = value;
                  });
                },
                validator: (value) => value == null ? "Selecione uma cidade." : null,
              ),

              const SizedBox(height: 25),

              Center(
                child: customElevatedButton(
                  onPressed: _selecionarImagem,
                  icon: Icons.image,
                  iconColor: const Color.fromARGB(255, 6, 41, 70),
                  backgroundColor: backgroundButton,
                  labelStyle: buttonTextStyle,
                  label: "Inserir Logo",
                ),
              ),

              const SizedBox(height: 15),

              if (kIsWeb && _imagemBase64 != null)
                Center(
                  child: Image.memory(
                    base64Decode(_imagemBase64!),
                    height: 120,
                  ),
                )
              else if (_imagem != null)
                Center(
                  child: Image.file(
                    _imagem!,
                    height: 120,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ================================
// TEXT FIELD PADRÃO
// ================================
Widget _buildTextField(TextEditingController controller, String label) {
  return Column(
    children: [
      const SizedBox(height: 14),
      TextFormField(
        controller: controller,
        decoration: buildInputDecoration(label),
        validator: (value) => value == null || value.isEmpty ? "Preencha $label" : null,
      ),
    ],
  );
}
