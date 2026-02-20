import 'dart:convert';
import 'dart:io';

import 'package:animate_do/animate_do.dart';
import 'package:checkutil/Login/login.dart';
import 'package:checkutil/Web/privacy_policy_screen.dart';
import 'package:checkutil/Web/terms_conditions_screen.dart';
import 'package:checkutil/Componentes/theme.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class PerfilUser extends StatefulWidget {
  const PerfilUser({super.key});

  @override
  State<PerfilUser> createState() => _PerfilUserState();
}

class _PerfilUserState extends State<PerfilUser> {
  final User? _user = FirebaseAuth.instance.currentUser;
  final ImagePicker _picker = ImagePicker();

  File? _imagem;
  String? _imagemBase64;

  String? nome;
  String? email;
  String? logoUrl;

  bool carregando = true;

  @override
  void initState() {
    super.initState();
    _carregarDadosUsuario();
  }

  // ============================
  // 🔥 CARREGAR DADOS FIRESTORE
  // ============================
  Future<void> _carregarDadosUsuario() async {
    try {
      final uidAuth = FirebaseAuth.instance.currentUser!.uid;

      final query = await FirebaseFirestore.instance
          .collection("users")
          .where("uid", isEqualTo: uidAuth)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        final data = query.docs.first.data();

        setState(() {
          nome = data["name"];
          email = data["email"];
          logoUrl = data["logoUrl"];
          carregando = false;
        });
      } else {
        setState(() => carregando = false);
      }
    } catch (e) {
      debugPrint("Erro ao carregar perfil: $e");
      setState(() => carregando = false);
    }
  }

  // ============================
  // 🔥 LOGOUT
  // ============================
  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginPage(
          placa: '',
          unidade: '',
          tipoVeiculo: '',
          tag: '',
          agendamentoId: '',
        ),
      ),
    );
  }

  // ============================
  // 🔥 SELECIONAR + UPLOAD FOTO
  // ============================
  Future<void> _selecionarImagem() async {
    final XFile? imagemSelecionada = await _picker.pickImage(source: ImageSource.gallery);

    if (imagemSelecionada == null) return;

    try {
      String? url;

      if (kIsWeb) {
        final bytes = await imagemSelecionada.readAsBytes();
        _imagemBase64 = base64Encode(bytes);
        url = await _uploadImageWeb(imagemSelecionada);
      } else {
        _imagem = File(imagemSelecionada.path);
        url = await _uploadImage(_imagem!);
      }

      if (url != null) {
        await FirebaseFirestore.instance
            .collection("users")
            .doc(_user!.uid)
            .update({"logoUrl": url});

        setState(() => logoUrl = url);

        _showMessage("Foto atualizada com sucesso!");
      }
    } catch (e) {
      _showMessage("Erro ao atualizar foto: $e");
    }
  }

  Future<String?> _uploadImage(File image) async {
    try {
      final imageName = DateTime.now().millisecondsSinceEpoch.toString();

      final ref = FirebaseStorage.instance.ref("logos_usuarios/$imageName");

      final upload = await ref.putFile(image);

      return await upload.ref.getDownloadURL();
    } catch (_) {
      return null;
    }
  }

  Future<String?> _uploadImageWeb(XFile image) async {
    try {
      final imageName = DateTime.now().millisecondsSinceEpoch.toString();

      final ref = FirebaseStorage.instance.ref("logos_usuarios/$imageName");

      final upload = await ref.putData(await image.readAsBytes());

      return await upload.ref.getDownloadURL();
    } catch (_) {
      return null;
    }
  }

  // ============================
  // 🔥 EXCLUIR CONTA COMPLETA
  // ============================
  Future<void> _excluirConta() async {
    final TextEditingController senhaController = TextEditingController();

    // 1. Modal pedindo senha
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Excluir Conta"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Essa ação é permanente.\n\n"
              "Para sua segurança, confirme sua senha antes de excluir a conta.",
            ),
            const SizedBox(height: 16),
            TextField(
              controller: senhaController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: "Digite sua senha",
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancelar"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              "Excluir",
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final senha = senhaController.text.trim();

    if (senha.isEmpty) {
      _showMessage("Digite sua senha para continuar.");
      return;
    }

    // 2. Mostrar Loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      // 3. Reautenticar usuário
      final credential = EmailAuthProvider.credential(
        email: email!,
        password: senha,
      );

      await _user!.reauthenticateWithCredential(credential);

      // 4. Apagar imagem do Storage (se existir)
      try {
        final storageRef = FirebaseStorage.instance.ref().child("logos_usuarios/${_user!.uid}.png");

        await storageRef.delete();
      } catch (e) {
        // Se não existir imagem, ignora
        debugPrint("Imagem não encontrada no Storage.");
      }

      // 5. Excluir Firestore
      await FirebaseFirestore.instance.collection("users").doc(_user!.uid).delete();

      // 6. Excluir conta Auth
      await _user!.delete();

      Navigator.pop(context); // Fecha Loading

      _showMessage("Conta excluída com sucesso!");

      // 7. Voltar para Login
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginPage(
            placa: '',
            unidade: '',
            tipoVeiculo: '',
            tag: '',
            agendamentoId: '',
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      Navigator.pop(context); // Fecha Loading

      if (e.code == "wrong-password") {
        _showMessage("Senha incorreta. Tente novamente.");
      } else if (e.code == "requires-recent-login") {
        _showMessage(
          "Sessão expirada. Faça login novamente antes de excluir.",
        );
      } else {
        _showMessage("Erro: ${e.message}");
      }
    } catch (e) {
      Navigator.pop(context); // Fecha Loading
      _showMessage("Erro inesperado: $e");
    }
  }

  // ============================
  // 🔥 TERMOS E PRIVACIDADE
  // ============================
  void _abrirTermos() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const TermsConditionsScreen(),
      ),
    );
  }

  void _abrirPrivacidade() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const PrivacyPolicyScreen(),
      ),
    );
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ============================
  // ✅ UI PREMIUM (LAYOUT TELA 1)
  // ============================
  @override
  Widget build(BuildContext context) {
    final profile = Theme.of(context).extension<ProfileTheme>()!;
    final cs = Theme.of(context).colorScheme;

    if (carregando) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: profile.background,
      body: Stack(
        children: [
          // Background Decorativo (igual Tela 1)
          Positioned(
            top: -100,
            right: -100,
            child: FadeInDown(
              duration: const Duration(seconds: 1),
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      profile.gradientStart.withOpacity(0.2),
                      profile.gradientEnd.withOpacity(0.1),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            left: -50,
            child: FadeInUp(
              duration: const Duration(seconds: 1),
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: profile.accentSuccess.withOpacity(0.1),
                ),
              ),
            ),
          ),

          // Conteúdo Principal
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    // Avatar + Editar Foto
                    ElasticIn(
                      duration: const Duration(milliseconds: 1200),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 130,
                            height: 130,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  profile.gradientStart,
                                  profile.gradientEnd,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: profile.glow.withOpacity(0.3),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                          ),
                          CircleAvatar(
                            radius: 58,
                            backgroundColor: profile.surface,
                            backgroundImage: logoUrl != null ? NetworkImage(logoUrl!) : null,
                            child: logoUrl == null
                                ? Icon(Icons.person, size: 55, color: profile.accentPrimary)
                                : null,
                          ),
                          Positioned(
                            bottom: 6,
                            right: 6,
                            child: InkWell(
                              onTap: _selecionarImagem,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: profile.surface,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 8,
                                    )
                                  ],
                                ),
                                child: Icon(Icons.edit_outlined,
                                    size: 20, color: profile.accentPrimary),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Nome + Email
                    Text(
                      nome ?? "Usuário",
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: profile.title,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      email ?? "",
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: profile.subtitle,
                          ),
                    ),

                    const SizedBox(height: 40),

                    // Termos + Privacidade
                    _buildMenuCard(
                      title: "Política de Privacidade",
                      icon: Icons.privacy_tip_outlined,
                      color: profile.accentSuccess,
                      onTap: _abrirPrivacidade,
                    ),
                    const SizedBox(height: 16),
                    _buildMenuCard(
                      title: "Termos e Condições",
                      icon: Icons.description_outlined,
                      color: profile.accentPrimary,
                      onTap: _abrirTermos,
                    ),

                    const SizedBox(height: 40),

                    // Botões Logout + Excluir
                    Row(
                      children: [
                        Expanded(
                          child: _buildActionButton(
                            title: "Sair",
                            icon: Icons.logout,
                            color: cs.onSurfaceVariant,
                            isOutlined: true,
                            onTap: _logout,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildActionButton(
                            title: "Excluir",
                            icon: Icons.delete_outline,
                            color: profile.accentDanger,
                            isOutlined: false,
                            onTap: _excluirConta,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================
  // UI Helpers Premium
  // ============================
  Widget _buildMenuCard({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final profile = Theme.of(context).extension<ProfileTheme>()!;
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: profile.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.outline.withOpacity(0.08)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded,
                  size: 16, color: cs.onSurfaceVariant.withOpacity(0.4)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required String title,
    required IconData icon,
    required Color color,
    required bool isOutlined,
    required VoidCallback onTap,
  }) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: isOutlined ? Colors.transparent : color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: isOutlined ? Border.all(color: color.withOpacity(0.3), width: 1.5) : null,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
