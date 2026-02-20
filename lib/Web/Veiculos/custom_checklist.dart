import 'package:checkutil/Componentes/colors.dart';
import 'package:checkutil/Componentes/tipografia.dart';
import 'package:checkutil/Services/equipamentos.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

class CustomChecklist extends StatefulWidget {
  const CustomChecklist({super.key});

  @override
  _CustomChecklistState createState() => _CustomChecklistState();
}

class _CustomChecklistState extends State<CustomChecklist> {
  final _formKey = GlobalKey<FormState>();
  String? unidadeSelecionada;
  String? selectedEquipment;
  String checklistName = '';
  List<Map<String, String>> checklistItems = [];
  List<Map<String, String>> equipmentList = [];

  @override
  void initState() {
    super.initState();
    unidadeSelecionada = Provider.of<UnidadeProvider>(context, listen: false).unidadeSelecionada;
  }

  void _addItem() {
    setState(() {
      checklistItems.add({'titulo': '', 'descricao': ''});
    });
  }

  Future<void> _saveChecklist() async {
    if (_formKey.currentState!.validate()) {
      try {
        String nomeChecklist = checklistName.trim();

        if (nomeChecklist.isEmpty) {
          _showSnackBar('Digite o nome do checklist.');
          return;
        }

        // 🔍 Verificação de duplicidade
        DocumentSnapshot existingDoc =
            await FirebaseFirestore.instance.collection('VeiculosGlobal').doc(nomeChecklist).get();

        if (existingDoc.exists) {
          _showSnackBar('Já existe um checklist com este nome.');
          return;
        }

        // ⚠️ Aqui estava o problema → você criava apenas SUBCOLEÇÃO.
        // Firestore não lista documentos que só possuem subcoleção.

        // ✅ 1. Criar o documento principal
        final checklistRef =
            FirebaseFirestore.instance.collection('VeiculosGlobal').doc(nomeChecklist);

        await checklistRef.set({
          'nome': nomeChecklist,
          'createdAt': DateTime.now(),
        });

        // 🔥 2. Adicionar cada item na subcoleção "Itens"
        for (var item in checklistItems) {
          await checklistRef.collection('Itens').add({
            'item': item,
            'createdAt': DateTime.now(),
            'status': 'pendente',
          });
        }

        // ✅ Mostra animação de sucesso
        await _showSuccessAnimation();

        // 🔹 Limpa o formulário
        setState(() {
          checklistName = '';
          checklistItems.clear();
        });
        _formKey.currentState!.reset();

        _showSnackBar('Checklist salvo com sucesso!');
      } catch (e) {
        // _showSnackBar('Erro ao salvar: $e');
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _showSuccessAnimation() async {
    await showDialog(
      context: context,
      barrierDismissible: false, // impede fechar antes de terminar
      builder: (BuildContext context) {
        Future.delayed(const Duration(seconds: 2), () {
          Navigator.of(context).pop(); // fecha automaticamente
        });

        return Center(
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 80,
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        automaticallyImplyLeading: false,
        elevation: 0,
        title: const Text('', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        actions: [
          const SizedBox(width: 10),
          customElevatedButton(
            onPressed: _saveChecklist,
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(0, 4, 0, 0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: EdgeInsets.zero, // Garantindo que não há margem extra
                  padding: EdgeInsets.zero,
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: Color.fromARGB(255, 216, 216, 216),
                        width: 1.0,
                      ), // Borda no topo
                      right: BorderSide(
                        color: Color.fromARGB(255, 216, 216, 216),
                        width: 1.0,
                      ), // Borda na direita
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(45, 20, 40, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Novo Checklist', style: headTextStyle),
                        const SizedBox(height: 40),
                        TextFormField(
                          style: TextStyle(
                            color: Colors.black,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Nome do Checklist',
                            labelStyle: bodyTextStyle,
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(5),
                              borderSide: const BorderSide(
                                  color: Color.fromARGB(255, 216, 216, 216)), // Cor correta
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(5),
                              borderSide: const BorderSide(
                                  color: Color(0xFF37474F), width: 2), // Cor ao focar
                            ),
                          ),
                          onChanged: (value) => checklistName = value,
                          validator: (value) =>
                              value == null || value.isEmpty ? 'Informe o nome do checklist' : null,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Itens do Checklist:',
                          style: secondaryTextStyle,
                        ),
                        const SizedBox(height: 10),
                        Column(
                          children: checklistItems.asMap().entries.map((entry) {
                            int index = entry.key;

                            return Card(
                              color: Colors.white, // 🔹 Fundo branco
                              surfaceTintColor:
                                  Colors.transparent, // 🔹 Evita escurecimento no Material 3
                              margin: const EdgeInsets.symmetric(vertical: 8),
                              shape: RoundedRectangleBorder(
                                side: const BorderSide(
                                    color: Color.fromARGB(255, 216, 216, 216),
                                    width: 1), // 🔹 Borda preta
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Column(
                                  children: [
                                    TextFormField(
                                      style: const TextStyle(color: Colors.black), // 🔹 Texto preto
                                      decoration: InputDecoration(
                                        labelText: 'Título do item ${index + 1}',
                                        labelStyle: bodyTextStyle,
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(5),
                                          borderSide: const BorderSide(
                                              color: Color.fromARGB(
                                                  255, 216, 216, 216)), // Cor correta
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(5),
                                          borderSide: const BorderSide(
                                              color: Color(0xFF37474F), width: 2), // Cor ao focar
                                        ),
                                      ),
                                      onChanged: (value) => checklistItems[index]['titulo'] = value,
                                      validator: (value) => value == null || value.isEmpty
                                          ? 'Informe o título'
                                          : null,
                                    ),
                                    const SizedBox(height: 8),
                                    TextFormField(
                                      style: const TextStyle(color: Colors.black),
                                      decoration: InputDecoration(
                                        labelText: 'Descrição do item ${index + 1}',
                                        labelStyle: bodyTextStyle,
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(5),
                                          borderSide: const BorderSide(
                                              color: Color.fromARGB(
                                                  255, 216, 216, 216)), // Cor correta
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(5),
                                          borderSide: const BorderSide(
                                              color: Color(0xFF37474F), width: 2), // Cor ao focar
                                        ),
                                      ),
                                      onChanged: (value) =>
                                          checklistItems[index]['descricao'] = value,
                                      validator: (value) => value == null || value.isEmpty
                                          ? 'Informe a descrição'
                                          : null,
                                    ),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: IconButton(
                                        icon: const Icon(Icons.delete, color: Colors.red),
                                        onPressed: () =>
                                            setState(() => checklistItems.removeAt(index)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton.icon(
                          onPressed: _addItem,
                          icon: const Icon(Icons.add),
                          label: const Text('Adicionar Item'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            side: const BorderSide(color: Colors.black),
                          ),
                        ),
                      ],
                    ),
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
