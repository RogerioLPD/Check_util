import 'dart:convert';
import 'dart:io';
import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Componentes/colors.dart';
import 'package:checkutil/Componentes/tipografia.dart';
import 'package:checkutil/Services/equipamentos.dart';
import 'package:checkutil/Services/ocorrencia_estado.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:signature/signature.dart';

class CadastrarOcorrenciaScreen extends StatefulWidget {
  final String tag;
  final String placa;
  final String unidade;
  final String tipoVeiculo;
  const CadastrarOcorrenciaScreen({
    required this.tag,
    required this.placa,
    required this.unidade,
    required this.tipoVeiculo,
    super.key,
  });

  @override
  State<CadastrarOcorrenciaScreen> createState() => _CadastrarOcorrenciaScreenState();
}

class _CadastrarOcorrenciaScreenState extends State<CadastrarOcorrenciaScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _ocorrenciaController = TextEditingController();
  final _nomeController = TextEditingController();
  File? _imagem; // Para Mobile
  String? _imagemBase64; // Para Web

  final ImagePicker _picker = ImagePicker();

  List unidades = [];
  List locais = []; // Lista para armazenar os locais
  String? unidadeSelecionada;
  String? localSelecionado; // Local selecionado
  String? statusSelecionado;
  String? userUid;
  int _vendaNumero = 1;
  String _observacoes = '';
  final SignatureController _signatureController = SignatureController(
    penStrokeWidth: 3,
    penColor: Colors.black,
  );
  bool _exibirBotaoSalvar = false;
  bool ocorrenciaEmEquipamento = false;
  String? statusEquipamento;
  final List<String> opcoesEquipamento = ['Equipamento em funcionamento', 'Equipamento parado'];

  late AnimationController _animController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    unidadeSelecionada = Provider.of<UnidadeProvider>(context, listen: false).unidadeSelecionada;
    _animController = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnimation = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _animController, curve: Curves.easeIn));

    _animController.forward();
    _initializeUser();
    _initializeVendaNumero();
    if (unidadeSelecionada != null) {
      _fetchLocais();
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    _ocorrenciaController.dispose();
    _nomeController.dispose();
    _signatureController.dispose();
    super.dispose();
  }

  Future<void> _initializeVendaNumero() async {
    // Obtenha o provedor de UnidadeProvider
    final unidadeProvider = Provider.of<UnidadeProvider>(context, listen: false);

    // Se não houver unidade selecionada, apenas retorna
    if (unidadeProvider.unidadeSelecionada == null) return;

    // Busque o último número de venda através do provider
    await unidadeProvider.buscarUltimoNumeroVenda();

    setState(() {
      // Adicione 1 ao último número de venda obtido
      _vendaNumero = (unidadeProvider.ultimoNumeroVenda ?? 0) + 1;
    });
  }

  Future<void> _initializeUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() {
        userUid = user.uid;
      });
    }
  }

  void _incrementarVendaNumero() {
    setState(() {
      _vendaNumero++;
      _exibirBotaoSalvar = true;
    });

    // Exibindo um SnackBar ao incrementar o número da venda
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                "Ocorrência cadastrada com sucesso! Não esqueça de salvar!",
                style: titleDrawerTextStyle,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.orange,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _fetchLocais() async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;

      if (userId == null) {
        throw Exception('Usuário não autenticado.');
      }

      if (unidadeSelecionada == null || unidadeSelecionada!.isEmpty) {
        return; // Não faz nada se a unidade não estiver selecionada
      }

      final querySnapshot = await FirebaseFirestore.instance
          .collection('Local_lista')
          .doc(userId)
          .collection('local')
          .where('unidade', isEqualTo: unidadeSelecionada)
          .get();

      setState(() {
        locais = querySnapshot.docs.map((doc) => doc['nome'] as String).toList();
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao buscar Locais: $e')));
    }
  }

  Future<void> _selecionarImagem() async {
    XFile? imagemSelecionada;

    if (kIsWeb) {
      // Web: abre a galeria
      imagemSelecionada = await _picker.pickImage(source: ImageSource.gallery);
    } else {
      // Mobile: abre a câmera
      imagemSelecionada = await _picker.pickImage(source: ImageSource.camera);
    }

    if (imagemSelecionada != null) {
      if (kIsWeb) {
        final bytes = await imagemSelecionada.readAsBytes();
        setState(() => _imagemBase64 = base64Encode(bytes));
      } else {
        setState(() => _imagem = File(imagemSelecionada!.path));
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

  Future<String?> _convertSignatureToBase64() async {
    final signatureBytes = await _signatureController.toPngBytes();
    if (signatureBytes == null) return null;
    return base64Encode(signatureBytes);
  }

  Future<void> _salvarOcorrencia() async {
    User? user = FirebaseAuth.instance.currentUser;
    String ocorrencia = _ocorrenciaController.text;
    String nome = _nomeController.text;

    final unidadeProvider = Provider.of<UnidadeProvider>(context, listen: false);

    if (unidadeProvider.unidadeSelecionada == null) {
      print("Nenhuma unidade selecionada.");
      return;
    }

    await unidadeProvider.buscarUltimoNumeroVenda();
    final ultimoNumero = unidadeProvider.ultimoNumeroVenda ?? 0;

    setState(() {
      _vendaNumero = ultimoNumero + 1;
    });

    String? unidade = Provider.of<UnidadeProvider>(context, listen: false).unidadeSelecionada;
    final ocorrenciaState = Provider.of<OcorrenciaEstado>(context, listen: false);

    if (_formKey.currentState!.validate()) {
      String? imagemUrl;
      String? assinaturaBase64 = await _convertSignatureToBase64();

      try {
        if (_imagem != null) {
          imagemUrl = await _uploadImage(_imagem!);
        }

        if (_imagemBase64 != null) {
          final bytes = base64Decode(_imagemBase64!);
          String imageName = DateTime.now().millisecondsSinceEpoch.toString();
          final storageRef =
              FirebaseStorage.instance.ref().child('checklist_images').child(imageName);
          final uploadTask = await storageRef.putData(bytes);
          imagemUrl = await uploadTask.ref.getDownloadURL();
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

        // Verifica se já existe ocorrência com o mesmo número
        QuerySnapshot existingVenda = await FirebaseFirestore.instance
            .collection('Empresas')
            .doc(empresaId)
            .collection('Ocorrencias') // <-- Sem .doc(userId)
            .where('_vendaNumero', isEqualTo: _vendaNumero)
            .get();

        if (existingVenda.docs.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Já existe um equipamento com o número de venda $_vendaNumero.'),
            ),
          );
          return;
        }

        // Salva globalmente, sem userId
        await FirebaseFirestore.instance
            .collection('Empresas')
            .doc(empresaId)
            .collection('Ocorrencias')
            .add({
          'ocorrencia': ocorrencia,
          'tag': widget.tag,
          'placa': widget.placa,
          'unidade': unidade,
          '_vendaNumero': _generateVendaNumero(_vendaNumero),
          'status': statusSelecionado,
          'imageUrl': imagemUrl,
          'nomeUsuario': nome,
          'assinatura': assinaturaBase64,
          "observacoes": _observacoes,
          'dataInicio':
              "${ocorrenciaState.dataInicio.year}-${ocorrenciaState.dataInicio.month.toString().padLeft(2, '0')}-${ocorrenciaState.dataInicio.day.toString().padLeft(2, '0')}",
          'horaInicio':
              "${ocorrenciaState.horaInicio.hour.toString().padLeft(2, '0')}:${ocorrenciaState.horaInicio.minute.toString().padLeft(2, '0')}",
          'dataTermino':
              "${ocorrenciaState.dataTermino.year}-${ocorrenciaState.dataTermino.month.toString().padLeft(2, '0')}-${ocorrenciaState.dataTermino.day.toString().padLeft(2, '0')}",
          'horaTermino':
              "${ocorrenciaState.horaTermino.hour.toString().padLeft(2, '0')}:${ocorrenciaState.horaTermino.minute.toString().padLeft(2, '0')}",
          'ocorrenciaEmEquipamento': ocorrenciaEmEquipamento,
          'statusEquipamento': ocorrenciaEmEquipamento ? statusEquipamento : null,
        });

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Ocorrência cadastrada com sucesso!')));

        // Limpar campos e estados
        _ocorrenciaController.clear();
        _nomeController.clear();
        setState(() {
          unidadeSelecionada = null;
          localSelecionado = null;
          _imagem = null;
          _imagemBase64 = null;
          _observacoes = '';
          ocorrenciaEmEquipamento = false;
          statusEquipamento = null;
        });

        // Navegar para nova tela
        Navigator.pop(context); // ✅ só volta se deu tudo certo
      } on FirebaseException catch (firebaseError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro do Firebase: $firebaseError')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar ocorrência: $e')),
        );
      }
    }
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final ocorrenciaState = context.read<OcorrenciaEstado>();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStartDate ? ocorrenciaState.dataInicio : ocorrenciaState.dataTermino,
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: textSecondary,
              onPrimary: Colors.white,
              onSurface: textSecondary,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: textSecondary),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      if (isStartDate) {
        ocorrenciaState.setDataInicio(picked);
      } else {
        ocorrenciaState.setDataTermino(picked);
      }
    }
  }

  Future<void> _selectTime(BuildContext context, bool isStartTime) async {
    final ocorrenciaState = context.read<OcorrenciaEstado>();
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: isStartTime ? ocorrenciaState.horaInicio : ocorrenciaState.horaTermino,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: textSecondary,
              onPrimary: Colors.white,
              onSurface: textSecondary,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: textSecondary),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      if (isStartTime) {
        ocorrenciaState.setHoraInicio(picked);
      } else {
        ocorrenciaState.setHoraTermino(picked);
      }
    }
  }

  String _generateVendaNumero(int number) {
    return number.toString().padLeft(4, '0'); // Gera o número no formato 0001
  }

  @override
  Widget build(BuildContext context) {
    unidadeSelecionada = context.watch<UnidadeProvider>().unidadeSelecionada ?? 'Nenhuma Unidade';

    final ocorrenciaState = context.watch<OcorrenciaEstado>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgGradient = isDark
        ? const LinearGradient(
            //begin: Alignment.topLeft,
            //end: Alignment.bottomRight,
            colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          )
        : const LinearGradient(
            //begin: Alignment.topLeft,
            //end: Alignment.bottomRight,
            colors: [Color(0xFFF8FAFC), Color(0xFFFFFFFF)],
          );

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        automaticallyImplyLeading: true, // seta de voltar automática
        title: const Text(''),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: Stack(
        children: [
          // Fundo com gradient (mesmo da HomeOcorrencia)
          Container(
            decoration: BoxDecoration(gradient: bgGradient),
          ),

          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Card superior com gradiente e ícone (mesmo design da HomeOcorrencia)
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                                colors: [Color(0xFFEE5A6F), Color(0xFFFF6B9D)]),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(
                                  Icons.report_problem_outlined,
                                  size: 40,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Nova Ocorrência',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(color: Colors.white),
                                    ),
                                    Text(
                                      'Relate o incidente',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(color: Colors.white.withOpacity(0.8)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Card do formulário com borda arredondada, sombra e borda lateral
                        _buildFormCard(ocorrenciaState),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormCard(OcorrenciaEstado ocorrenciaState) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus(); // 👈 fecha o teclado ao tocar fora
      },
      child: Material(
        color: Colors.transparent,
        elevation: 4,
        shadowColor: Colors.black.withOpacity(0.2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // Título / campo ocorrência
              _buildTextField(_ocorrenciaController, 'Título da Ocorrência'),
              const SizedBox(height: 16),

              // Campo de imagem estilizado como card branco (pedido)
              GestureDetector(
                onTap: _selecionarImagem,
                child: Container(
                  width: 260,
                  height: 180,
                  decoration: BoxDecoration(
                    color: const Color.fromARGB(253, 60, 60, 60),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: _imagem == null && _imagemBase64 == null
                      ? const Icon(Icons.camera_alt, color: Colors.white, size: 50)
                      : (kIsWeb && _imagemBase64 != null)
                          ? Image.memory(base64Decode(_imagemBase64!), fit: BoxFit.cover)
                          : (_imagem != null)
                              ? Image.file(_imagem!, fit: BoxFit.cover)
                              : const Icon(Icons.camera_alt, color: Colors.white, size: 50),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Clique para selecionar a imagem da Ocorrência',
                style: TextStyle(color: Colors.grey[700]),
              ),

              const SizedBox(height: 16),

              // Switch e status equipamento
              SwitchListTile(
                title: const Text('A ocorrência é em um equipamento?'),
                value: ocorrenciaEmEquipamento,
                onChanged: (value) {
                  setState(() {
                    ocorrenciaEmEquipamento = value;
                    if (!value) statusEquipamento = null;
                  });
                },
              ),
              if (ocorrenciaEmEquipamento)
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Status do Equipamento',
                    border: OutlineInputBorder(),
                  ),
                  value: statusEquipamento,
                  onChanged: (String? newValue) {
                    setState(() {
                      statusEquipamento = newValue;
                    });
                  },
                  items: opcoesEquipamento.map((String opcao) {
                    return DropdownMenuItem<String>(
                      value: opcao,
                      child: Text(opcao),
                    );
                  }).toList(),
                ),

              const SizedBox(height: 16),

              // Campo nome / observações e assinatura em cards brancos
              _buildTextField(_nomeController, 'Insira seu nome'),
              const SizedBox(height: 16),

              // Assinatura em card branco com título

              const Text('Assinatura do usuário:', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Container(
                width: 260,
                height: 150,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Signature(
                  controller: _signatureController,
                  backgroundColor: Colors.white,
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => _signatureController.clear(),
                    child: const Text('Limpar assinatura'),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Data/hora/status blocks (adaptados da tela 2)
              _buildVendaUnidadeRow(),
              const SizedBox(height: 16),
              Text('Data de início:'),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color.fromARGB(255, 216, 216, 216), width: 1),
                  borderRadius: BorderRadius.circular(5),
                ),
                alignment: Alignment.centerLeft,
                height: 48,
                child: Row(
                  children: [
                    Text(
                      '${ocorrenciaState.dataInicio.day.toString().padLeft(2, '0')}/'
                      '${ocorrenciaState.dataInicio.month.toString().padLeft(2, '0')}/'
                      '${ocorrenciaState.dataInicio.year}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.calendar_today),
                      onPressed: () {
                        _selectDate(context, true); // Selecionar data de início
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text('Hora de início:'),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color.fromARGB(255, 216, 216, 216), width: 1),
                  borderRadius: BorderRadius.circular(5),
                ),
                alignment: Alignment.centerLeft,
                height: 48,
                child: Row(
                  children: [
                    Text(
                      '${ocorrenciaState.horaInicio.hour.toString().padLeft(2, '0')}:'
                      '${ocorrenciaState.horaInicio.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.access_time),
                      onPressed: () {
                        _selectTime(context, true); // Selecionar hora de início
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text('Data de término:'),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color.fromARGB(255, 216, 216, 216), width: 1),
                  borderRadius: BorderRadius.circular(5),
                ),
                alignment: Alignment.centerLeft,
                height: 48,
                child: Row(
                  children: [
                    Text(
                      '${ocorrenciaState.dataTermino.day.toString().padLeft(2, '0')}/'
                      '${ocorrenciaState.dataTermino.month.toString().padLeft(2, '0')}/'
                      '${ocorrenciaState.dataTermino.year}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.calendar_today),
                      onPressed: () {
                        _selectDate(context, false); // Selecionar data de término
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text('Hora de término:'),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color.fromARGB(255, 216, 216, 216), width: 1),
                  borderRadius: BorderRadius.circular(5),
                ),
                alignment: Alignment.centerLeft,
                height: 48,
                child: Row(
                  children: [
                    Text(
                      '${ocorrenciaState.horaTermino.hour.toString().padLeft(2, '0')}:'
                      '${ocorrenciaState.horaTermino.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.access_time),
                      onPressed: () {
                        _selectTime(context, false); // Selecionar hora de término
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Observações maior (mantendo funcionalidade)
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Observações:',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.shadow,
                        )),
                    const SizedBox(height: 8),
                    TextFormField(
                      initialValue: _observacoes,
                      maxLines: 6,
                      onChanged: (value) => setState(() => _observacoes = value),
                      style: const TextStyle(
                        color: Colors.black, // cor do texto inserido
                      ),
                      decoration: InputDecoration(
                        hintText: 'Insira as observações aqui',
                        hintStyle: TextStyle(
                          color: Colors.grey[500],
                        ),
                        border: InputBorder.none,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                dropdownColor: Colors.black, // Fundo do menu — pode ajustar se quiser
                style: const TextStyle(color: Colors.white), // Texto selecionado branco
                iconEnabledColor: Colors.white, // Ícone da seta branco
                decoration: InputDecoration(
                  labelText: 'Status',
                  labelStyle: const TextStyle(color: Colors.white),
                  enabledBorder: OutlineInputBorder(
                    borderSide: const BorderSide(color: Colors.white),
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: const BorderSide(color: Colors.white, width: 2),
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                  ),
                ),
                value: statusSelecionado,
                items:
                    ['Pendente', 'Realizado', 'Analisado'].map<DropdownMenuItem<String>>((status) {
                  return DropdownMenuItem<String>(
                    value: status,
                    child: Text(
                      status,
                      style: const TextStyle(color: Colors.white), // Texto dos itens branco
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    statusSelecionado = value;
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return 'Por favor, selecione o status.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 16),
              // Nome + assinatura actions kept in original style
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Nome:',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.shadow,
                        )),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _nomeController,
                      style: const TextStyle(
                        color: Colors.black, // cor do texto inserido
                      ),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('Assinatura (ações):',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () {
                            _signatureController.clear();
                            _nomeController.clear();
                          },
                          icon: const Icon(Icons.cancel),
                          label: const Text('Limpar'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color.fromARGB(193, 195, 204, 218),
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () async {
                            final signatureImage = await _signatureController.toPngBytes();
                            final String nome = _nomeController.text.trim();
                            if (nome.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    "Por favor, preencha o nome antes de salvar.",
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }
                            if (signatureImage != null) {
                              // Salvar assinatura no banco de dados ou fazer upload
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Row(
                                  children: [
                                    const Icon(
                                      Icons.check_circle_outline,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        "Assinatura salva com sucesso! ",
                                        style: titleDrawerTextStyle,
                                      ),
                                    ),
                                  ],
                                ),
                                backgroundColor: Colors.orange,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                duration: const Duration(seconds: 4),
                              ),
                            );
                          },
                          icon: const Icon(Icons.check),
                          label: const Text('Salvar'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Botões de ação (Finalizar Ocorrência e Salvar)
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _incrementarVendaNumero,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text('Finalizar Ocorrência'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _salvarOcorrencia,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: LightModeColors.lightSecondary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text('Salvar Ocorrência'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVendaUnidadeRow() {
    final ultimoNumero = context.watch<UnidadeProvider>().ultimoNumeroVenda ?? 0;
    final vendaNumero = ultimoNumero + 1;
    unidadeSelecionada = context.watch<UnidadeProvider>().unidadeSelecionada ?? 'Nenhuma Unidade';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  "Ocorrência nº: ${_generateVendaNumero(vendaNumero)}",
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  "Unidade: ${unidadeSelecionada ?? 'Nenhuma Unidade Selecionada'}",
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(TextEditingController controller, String label) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
      validator: (value) => value == null || value.isEmpty ? 'Campo obrigatório' : null,
    );
  }
}
