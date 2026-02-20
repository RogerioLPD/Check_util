import 'dart:convert';
import 'dart:typed_data';
import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Test/models/vehicle.dart';
import 'package:checkutil/Test/services/vehicle_service.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class VehicleFormPage extends StatefulWidget {
  const VehicleFormPage({super.key});

  @override
  State<VehicleFormPage> createState() => _VehicleFormPageState();
}

class _VehicleFormPageState extends State<VehicleFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _plateController = TextEditingController();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _yearController = TextEditingController();
  final _service = VehicleService();
  final _imagePicker = ImagePicker();
  Uint8List? _imageBytes;
  String? _imageBase64;
  List<Vehicle> _vehicles = [];

  @override
  void initState() {
    super.initState();
    _loadVehicles();
  }

  Future<void> _loadVehicles() async {
    final vehicles = await _service.getAllVehicles();
    setState(() => _vehicles = vehicles);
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

  Future<void> _saveVehicle() async {
    if (_formKey.currentState!.validate()) {
      final now = DateTime.now();
      final vehicle = Vehicle(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        plate: _plateController.text,
        brand: _brandController.text,
        model: _modelController.text,
        year: int.parse(_yearController.text),
        imagePath: null,
        imageBase64: _imageBase64,
        createdAt: now,
        updatedAt: now,
      );
      await _service.addVehicle(vehicle);
      _clearForm();
      _loadVehicles();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Veículo cadastrado com sucesso!')));
      }
    }
  }

  void _clearForm() {
    _plateController.clear();
    _brandController.clear();
    _modelController.clear();
    _yearController.clear();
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
          'Cadastro de Veículos',
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(color: Theme.of(context).colorScheme.primary),
        ),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        iconTheme: IconThemeData(color: Theme.of(context).colorScheme.primary),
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
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.05),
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
                            color: LightModeColors.lightTertiary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: LightModeColors.lightTertiary.withValues(alpha: 0.3),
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
                                      color: LightModeColors.lightTertiary,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Adicionar Imagem',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: LightModeColors.lightTertiary,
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
                          icon: const Icon(
                            Icons.photo_camera,
                            color: LightModeColors.lightTertiary,
                          ),
                          label: const Text('Tirar foto'),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                          onPressed: () => _pickImage(source: ImageSource.gallery),
                          icon: const Icon(
                            Icons.photo_library,
                            color: LightModeColors.lightTertiary,
                          ),
                          label: const Text('Galeria'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    _CustomTextField(controller: _plateController, label: 'Placa', icon: Icons.pin),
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
                      icon: Icons.directions_car,
                    ),
                    const SizedBox(height: 16),
                    _CustomTextField(
                      controller: _yearController,
                      label: 'Ano',
                      icon: Icons.calendar_today,
                      isNumber: true,
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _saveVehicle,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          foregroundColor: Theme.of(context).colorScheme.onPrimary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        child: Text(
                          'Salvar Veículo',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_vehicles.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Veículos Cadastrados',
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
                itemCount: _vehicles.length,
                itemBuilder: (context, index) {
                  final vehicle = _vehicles[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.05),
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
                            color: LightModeColors.lightTertiary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: vehicle.imageBase64 != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.memory(
                                    base64Decode(vehicle.imageBase64!),
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : Icon(Icons.directions_car, color: LightModeColors.lightTertiary),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(vehicle.plate, style: Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 4),
                              Text(
                                '${vehicle.brand} ${vehicle.model}',
                                style: Theme.of(
                                  context,
                                ).textTheme.bodySmall?.copyWith(color: Colors.grey),
                              ),
                              Text(
                                'Ano: ${vehicle.year}',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: LightModeColors.lightTertiary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: LightModeColors.lightError),
                          onPressed: () async {
                            await _service.deleteVehicle(vehicle.id);
                            _loadVehicles();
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
    _plateController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _yearController.dispose();
    super.dispose();
  }
}

class _CustomTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool isNumber;

  const _CustomTextField({
    required this.controller,
    required this.label,
    required this.icon,
    this.isNumber = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: LightModeColors.lightTertiary),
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
          borderSide: const BorderSide(color: LightModeColors.lightTertiary, width: 2),
        ),
        filled: true,
        fillColor: Colors.grey.withValues(alpha: 0.05),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Campo obrigatório';
        if (isNumber && int.tryParse(value) == null) return 'Digite um número válido';
        return null;
      },
    );
  }
}
