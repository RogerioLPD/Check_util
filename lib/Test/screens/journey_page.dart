import 'dart:convert';
import 'dart:typed_data';
import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Test/services/journey_service.dart';
import 'package:checkutil/Test/widgets/app_scaffold.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class JourneyPage extends StatefulWidget {
  final String placa;
  final String tipoVeiculo;
  final String unidade;
  const JourneyPage(
      {required this.placa, required this.unidade, required this.tipoVeiculo, super.key});

  @override
  State<JourneyPage> createState() => _JourneyPageState();
}

class _JourneyPageState extends State<JourneyPage> {
  final _service = JourneyService();
  final _formKeyStart = GlobalKey<FormState>();
  final _formKeyEnd = GlobalKey<FormState>();
  final _kmStartController = TextEditingController();
  final _kmEndController = TextEditingController();
  final _picker = ImagePicker();
  String? jornadaId;

  JourneyState? _state;
  Uint8List? _startPhotoBytes;
  Uint8List? _endPhotoBytes;
  String realPlaca = "";

  @override
  void initState() {
    super.initState();
    carregarPlaca();
    _loadState();
  }

  void carregarPlaca() {
    realPlaca = widget.placa ?? "";

    if (realPlaca.isEmpty) {
      final uri = Uri.base;

      if (uri.queryParameters['placa'] != null) {
        realPlaca = uri.queryParameters['placa']!;
      } else if (uri.fragment.contains('?')) {
        final fragmentParams = Uri.splitQueryString(uri.fragment.split('?').last);
        realPlaca = fragmentParams['placa'] ?? "";
      }
    }
  }

  Future<void> _loadState() async {
    final s = await _service.getTempState();
    setState(() => _state = s as JourneyState?);
  }

  Future<void> _pickStartPhoto() async {
    final x = await _picker.pickImage(source: ImageSource.camera, imageQuality: 75, maxWidth: 1600);
    if (x == null) return;
    final b = await x.readAsBytes();
    setState(() => _startPhotoBytes = b);
  }

  Future<void> _pickEndPhoto() async {
    final x = await _picker.pickImage(source: ImageSource.camera, imageQuality: 75, maxWidth: 1600);
    if (x == null) return;
    final b = await x.readAsBytes();
    setState(() => _endPhotoBytes = b);
  }

  // ---------------------------------------------------------
  // INICIAR JORNADA
  // ---------------------------------------------------------
  Future<void> _startJourney() async {
    if (!_formKeyStart.currentState!.validate() || _startPhotoBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tire a foto inicial do veículo.")),
      );
      return;
    }

    final state = JourneyState(
      status: "in_progress",
      startKm: int.parse(_kmStartController.text),
      startAt: DateTime.now(),
    );

    // 🔥 SALVA JORNADA ATIVA NO FIRESTORE
    final id = await _service.saveActiveJourney(
      journey: state,
      placa: realPlaca,
      tipoVeiculo: widget.tipoVeiculo,
      unidade: widget.unidade,
      startPhotoBytes: _startPhotoBytes!,
    );

    // Guarda o ID
    jornadaId = id;

    // Salva estado temporário
    await _service.setTempState(state, id);

    setState(() {
      _state = state;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Jornada iniciada com sucesso!")),
    );
  }

  // ---------------------------------------------------------
  // FINALIZAR JORNADA (INTEGRAÇÃO TOTAL COM O SERVICE)
  // ---------------------------------------------------------
  Future<void> _finishJourney() async {
    if (!_formKeyEnd.currentState!.validate() || _endPhotoBytes == null) {
      if (_endPhotoBytes == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tire a foto final do veículo.')),
        );
      }
      return;
    }

    final current = _state!;
    final endKm = int.parse(_kmEndController.text);

    if (current.startKm != null && endKm < current.startKm!) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('KM final não pode ser menor que o inicial.')),
      );
      return;
    }

    final finished = JourneyState(
      status: 'Finalizada',
      startKm: current.startKm,
      startAt: current.startAt,
      endKm: endKm,
      endAt: DateTime.now(),
    );

    // 🔥 SALVA DEFINITIVO NO FIRESTORE
    // 🔥 MOSTRA LOADING
    _showLoadingDialog();

// 🔥 SALVA DEFINITIVO NO FIRESTORE
    await _service.finishJourney(
      jornadaId: jornadaId!,
      journey: finished,
      endPhotoBytes: _endPhotoBytes!,
    );

// 🔥 FECHA LOADING
    if (mounted) Navigator.of(context, rootNavigator: true).pop();

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (ctx) {
        final distance = (finished.startKm != null && finished.endKm != null)
            ? (finished.endKm! - finished.startKm!).toString()
            : '-';

        return AlertDialog(
          title: const Text('Jornada finalizada'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Início: ${_formatDateTime(finished.startAt)}'),
              Text('Fim: ${_formatDateTime(finished.endAt)}'),
              const SizedBox(height: 8),
              Text('KM inicial: ${finished.startKm}'),
              Text('KM final: ${finished.endKm}'),
              Text('Distância: $distance km'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await _service.clearTemp();
                if (mounted) Navigator.of(ctx).pop();
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );

    await _service.clearTemp();
    jornadaId = null;

    setState(() {
      _state = null;
      _startPhotoBytes = null;
      _endPhotoBytes = null;
      _kmStartController.clear();
      _kmEndController.clear();
    });
  }

  Future<void> _resetJourney() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Resetar jornada'),
        content: const Text(
          'Isso irá cancelar a jornada atual e limpar todos os dados não finalizados. '
          'Essa ação não pode ser desfeita.\n\nDeseja continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Resetar'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // 🔹 Limpa estado temporário
      await _service.clearTemp();

      // 🔹 Remove jornada ativa no Firestore
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

      final empresaId = userDoc.data()?['empresaId'] as String?;
      if (empresaId != null && empresaId.trim().isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('Empresas')
            .doc(empresaId)
            .collection('Jornadas')
            .doc(user.uid)
            .delete();
      }

      // 🔹 Limpa estado local
      setState(() {
        _state = null;
        _startPhotoBytes = null;
        _endPhotoBytes = null;
        _kmStartController.clear();
        _kmEndController.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Jornada resetada com sucesso.')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao resetar jornada: $e')),
      );
    }
  }

  Future<void> _showLoadingDialog() async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 48,
                  height: 48,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
                const SizedBox(height: 20),
                Text(
                  'Finalizando jornada...',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Salvando informações com segurança',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------
  // FORMATAR DATA
  // ---------------------------------------------------------
  String _formatDateTime(DateTime? dt) {
    if (dt == null) return '-';
    final d = dt;
    two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  // ---------------------------------------------------------
  // UI (NÃO ALTERADA)
  // ---------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final hasActive = _state?.status == 'in_progress';
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        automaticallyImplyLeading: true, // seta de voltar automática
        title: const Text(''),
        elevation: 0,
        backgroundColor: Colors.transparent,
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          FocusScope.of(context).unfocus();
        },
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [Color(0xFF0F172A), Color(0xFF1E293B)]
                  : [Color(0xFFF8FAFC), Colors.white],
            ),
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 120),
                  _HeaderCard(hasActive: hasActive, state: _state),
                  const SizedBox(height: 24),
                  if (!hasActive) _StartForm(),
                  if (hasActive) _EndForm(),
                  if (hasActive) ...[
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _resetJourney,
                        icon: const Icon(Icons.restart_alt, color: Colors.red),
                        label: const Text(
                          'Resetar jornada',
                          style: TextStyle(color: Colors.red),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.red),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _kmStartController.dispose();
    _kmEndController.dispose();
    super.dispose();
  }

  // MANTIDO IGUAL
  Widget _StartForm() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Form(
        key: _formKeyStart,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Início da Jornada',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: LightModeColors.lightTertiary),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _PhotoBox(
                  label: 'Foto inicial',
                  bytes: _startPhotoBytes,
                  onTap: _pickStartPhoto,
                  accent: LightModeColors.lightTertiary,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _kmStartController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'KM inicial',
                      prefixIcon: const Icon(Icons.speed, color: LightModeColors.lightTertiary),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Obrigatório';
                      if (int.tryParse(v) == null) return 'Número inválido';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.event, color: LightModeColors.lightTertiary),
                const SizedBox(width: 8),
                Text('Data e hora: ${_formatDateTime(DateTime.now())}'),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _startJourney,
                style: ElevatedButton.styleFrom(
                  backgroundColor: LightModeColors.lightTertiary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Iniciar jornada'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // MANTIDO IGUAL
  Widget _EndForm() {
    final s = _state!;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Form(
        key: _formKeyEnd,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Final da Jornada',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: LightModeColors.lightPrimary),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _PhotoBox(
                  label: 'Foto final',
                  bytes: _endPhotoBytes,
                  onTap: _pickEndPhoto,
                  accent: LightModeColors.lightPrimary,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _kmEndController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'KM final',
                      prefixIcon: const Icon(Icons.speed, color: LightModeColors.lightPrimary),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Obrigatório';
                      final n = int.tryParse(v);
                      if (n == null) return 'Número inválido';
                      if (s.startKm != null && n < s.startKm!)
                        return 'Não pode ser menor que ${s.startKm}';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.event_available, color: LightModeColors.lightPrimary),
                const SizedBox(width: 8),
                Text('Início: ${_formatDateTime(s.startAt)}  •  KM: ${s.startKm ?? '-'}'),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _finishJourney,
                style: ElevatedButton.styleFrom(
                  backgroundColor: LightModeColors.lightPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Finalizar jornada'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      );
}

// MANTIDO IGUAL
class _HeaderCard extends StatefulWidget {
  final bool hasActive;
  final JourneyState? state;
  const _HeaderCard({required this.hasActive, required this.state});

  @override
  State<_HeaderCard> createState() => _HeaderCardState();
}

class _HeaderCardState extends State<_HeaderCard> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 4))
      ..repeat(reverse: true);
    _anim = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final colors = widget.hasActive
            ? [const Color(0xFF6C63FF), const Color(0xFF5F27CD)]
            : [const Color(0xFF10AC84), const Color(0xFF00D9C0)];
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: colors,
              //begin: Alignment.topLeft,
              //end: Alignment.bottomRight,
              stops: [0.2 + 0.1 * _anim.value, 0.9],
            ),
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
                child: Icon(
                  widget.hasActive ? Icons.flag_outlined : Icons.route_outlined,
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
                      widget.hasActive ? 'Jornada em andamento' : 'Nova Jornada',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white),
                    ),
                    Text(
                      widget.hasActive ? 'Finalize a sua viagem' : 'Registre sua viagem',
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withOpacity(0.8),
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PhotoBox extends StatelessWidget {
  final String label;
  final Uint8List? bytes;
  final VoidCallback onTap;
  final Color accent;

  const _PhotoBox({
    required this.label,
    required this.bytes,
    required this.onTap,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 120,
        height: 120,
        decoration: BoxDecoration(
          color: accent.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withOpacity(0.3), width: 2),
        ),
        child: bytes != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(bytes!, fit: BoxFit.cover),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.camera_alt, color: accent, size: 28),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: accent),
                  ),
                ],
              ),
      ),
    );
  }
}
