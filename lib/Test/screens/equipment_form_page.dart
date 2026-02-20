import 'dart:convert';
import 'dart:typed_data';
import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Test/models/equipment_cliente.dart';
import 'package:checkutil/Test/services/equipment.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class EquipmentFormPage extends StatefulWidget {
  const EquipmentFormPage({super.key});

  @override
  State<EquipmentFormPage> createState() => _EquipmentFormPageState();
}

class _EquipmentFormPageState extends State<EquipmentFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _typeController = TextEditingController();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _tagController = TextEditingController();
  final _service = EquipmentService();
  final _imagePicker = ImagePicker();
  Uint8List? _imageBytes;
  String? _imageBase64;
  List<Equipment> _equipments = [];

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadEquipments();
  }

  Future<void> _loadEquipments() async {
    final equipments = await _service.getAllEquipments();
    setState(() => _equipments = equipments.cast<Equipment>());
  }

  Future<void> _pickImage({ImageSource source = ImageSource.gallery}) async {
    final XFile? image = await _imagePicker.pickImage(
      source: source,
      imageQuality: 75,
      maxWidth: 1600,
    );
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _imageBytes = bytes;
        _imageBase64 = base64Encode(bytes);
      });
    }
  }

  Future<void> _saveEquipment() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      try {
        final now = DateTime.now();
        final equipment = Equipment(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: _nameController.text,
          type: _typeController.text,
          brand: _brandController.text,
          model: _modelController.text,
          tag: _tagController.text,
          imagePath: null,
          imageBase64: _imageBase64,
          createdAt: now,
          updatedAt: now,
        );
        await _service.addEquipment(equipment);
        _clearForm();
        await _loadEquipments();
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Equipamento cadastrado com sucesso!')));
        }
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  void _clearForm() {
    _nameController.clear();
    _typeController.clear();
    _brandController.clear();
    _modelController.clear();
    _tagController.clear();
    setState(() {
      _imageBytes = null;
      _imageBase64 = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'Cadastro de Equipamentos',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(color: Theme.of(context).colorScheme.primary),
        ),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        iconTheme: const IconThemeData(color: LightModeColors.lightPrimary),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: GestureDetector(
                        onTap: () => _pickImage(source: ImageSource.gallery),
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: LightModeColors.lightPrimary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: LightModeColors.lightPrimary.withValues(alpha: 0.3),
                              width: 2,
                            ),
                          ),
                          child: _imageBytes != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(18),
                                  child: Image.memory(_imageBytes!, fit: BoxFit.cover),
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.add_photo_alternate,
                                      size: 40,
                                      color: LightModeColors.lightPrimary,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Adicionar Imagem',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: LightModeColors.lightPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _pickImage(source: ImageSource.camera),
                          icon: const Icon(Icons.photo_camera, color: LightModeColors.lightPrimary),
                          label: const Text('Tirar foto'),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                          onPressed: () => _pickImage(source: ImageSource.gallery),
                          icon: const Icon(
                            Icons.photo_library,
                            color: LightModeColors.lightPrimary,
                          ),
                          label: const Text('Galeria'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    _CustomTextField(
                      controller: _nameController,
                      label: 'Nome do Equipamento',
                      icon: Icons.precision_manufacturing,
                    ),
                    const SizedBox(height: 16),
                    _CustomTextField(
                      controller: _typeController,
                      label: 'Tipo',
                      icon: Icons.category,
                    ),
                    const SizedBox(height: 16),
                    _CustomTextField(
                      controller: _brandController,
                      label: 'Marca',
                      icon: Icons.business,
                    ),
                    const SizedBox(height: 16),
                    _CustomTextField(
                      controller: _modelController,
                      label: 'Modelo',
                      icon: Icons.model_training,
                    ),
                    const SizedBox(height: 16),
                    _CustomTextField(controller: _tagController, label: 'Tag', icon: Icons.tag),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _saveEquipment,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          foregroundColor: Theme.of(context).colorScheme.onPrimary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 2,
                        ),
                        child: _isLoading
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      color: Theme.of(context).colorScheme.onPrimary,
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    'Salvando...',
                                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                      color: Theme.of(context).colorScheme.onPrimary,
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                'Salvar Equipamento',
                                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                  color: Theme.of(context).colorScheme.onPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_equipments.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Equipamentos Cadastrados',
                    style: Theme.of(
                      context,
                    ).textTheme.titleLarge?.copyWith(color: LightModeColors.lightPrimary),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24),
                itemCount: _equipments.length,
                itemBuilder: (context, index) {
                  final equipment = _equipments[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: LightModeColors.lightInversePrimary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: equipment.imageBase64 != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.memory(
                                    base64Decode(equipment.imageBase64!),
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : Icon(
                                  Icons.precision_manufacturing,
                                  color: LightModeColors.lightInversePrimary,
                                ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(equipment.name, style: Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 4),
                              Text(
                                '${equipment.brand} ${equipment.model}',
                                style: Theme.of(
                                  context,
                                ).textTheme.bodySmall?.copyWith(color: Colors.grey),
                              ),
                              Text(
                                'Tag: ${equipment.tag}',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: LightModeColors.lightPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: LightModeColors.lightError),
                          onPressed: () async {
                            await _service.deleteEquipment(equipment.id);
                            _loadEquipments();
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _typeController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _tagController.dispose();
    super.dispose();
  }
}

class _CustomTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;

  const _CustomTextField({required this.controller, required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: LightModeColors.lightPrimary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: LightModeColors.lightPrimary, width: 2),
        ),
        filled: true,
        fillColor: Colors.grey.withValues(alpha: 0.05),
      ),
      validator: (value) => value == null || value.isEmpty ? 'Campo obrigatório' : null,
    );
  }
}
