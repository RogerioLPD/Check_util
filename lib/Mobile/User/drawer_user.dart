import 'dart:ui';

import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Login/login.dart';
import 'package:checkutil/Mobile/User%20Inspect/checklist_equipamento.dart';
import 'package:checkutil/Pages/perfil_user.dart';
import 'package:checkutil/Services/equipamentos.dart';
import 'package:checkutil/Test/screens/journey_page.dart';
import 'package:checkutil/Test/screens/occurrence_page.dart';
import 'package:checkutil/Test/screens/qr_scanner_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class DrawerUser extends StatefulWidget {
  final String tag;
  final String unidade;
  final String agendamentoId;
  const DrawerUser(
      {super.key, required this.tag, required this.unidade, required this.agendamentoId});

  @override
  State<DrawerUser> createState() => _DrawerUserState();
}

class _DrawerUserState extends State<DrawerUser> {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Stack(
        children: [
          // 🔹 Fundo com gradiente + blur (efeito vidro)
          ClipRRect(
            borderRadius: BorderRadius.zero,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                      Theme.of(context).colorScheme.surface.withValues(alpha: 0.85),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 🔹 Conteúdo da Drawer
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _AnimatedHeader(),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color:
                          Colors.white.withValues(alpha: 0.05), // leve sobreposição para contraste
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(32),
                        topRight: Radius.circular(32),
                      ),
                    ),
                    child: ListView(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      children: [
                        _DrawerItem(
                          icon: Icons.qr_code_scanner,
                          title: 'Escanear QR Code',
                          color: Theme.of(context).colorScheme.primary,
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const QrScannerPage()),
                            );
                          },
                        ),
                        _DrawerItem(
                          icon: Icons.report_problem_outlined,
                          title: 'Ocorrência',
                          color: Theme.of(context).colorScheme.primary,
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const OccurrencePage()),
                            );
                          },
                        ),
                        _DrawerItem(
                          icon: Icons.assignment_outlined,
                          title: 'Realizar Inspeção',
                          color: Theme.of(context).colorScheme.primary,
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChecklistEquipamentoScreen(
                                  tag: widget.tag,
                                  unidade: widget.unidade,
                                  agendamentoId: widget.agendamentoId,
                                ),
                              ),
                            );
                          },
                        ),
                        _DrawerItem(
                          icon: Icons.person,
                          title: 'Perfil',
                          color: Theme.of(context).colorScheme.primary,
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const PerfilUser()),
                            );
                          },
                        ),
                        const Divider(),
                        _DrawerItem(
                          icon: Icons.logout,
                          title: 'Logout',
                          color: Theme.of(context).colorScheme.primary,
                          onTap: () async {
                            await _auth.signOut();
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const LoginPage(
                                  placa: '',
                                  unidade: '',
                                  tipoVeiculo: '',
                                  tag: '',
                                  agendamentoId: '',
                                ),
                              ),
                              (Route<dynamic> route) => false,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOut,
        builder: (context, t, child) => Transform.translate(
          offset: Offset(0, (1 - t) * 8),
          child: Opacity(opacity: t, child: child),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(color: color),
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios, color: color, size: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedHeader extends StatefulWidget {
  const _AnimatedHeader();

  @override
  State<_AnimatedHeader> createState() => _AnimatedHeaderState();
}

class _AnimatedHeaderState extends State<_AnimatedHeader> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final User? _user = FirebaseAuth.instance.currentUser;

  String? userName;
  String? userEmail;
  String? photoUrl;

  List<String> unidades = [];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

    _fetchUserData();
    _carregarUnidades();
  }

  Future<void> _fetchUserData() async {
    User? user = _auth.currentUser;
    if (user == null) return;

    final query =
        await _firestore.collection('users').where('uid', isEqualTo: user.uid).limit(1).get();

    if (query.docs.isNotEmpty) {
      final userDoc = query.docs.first;

      debugPrint('Nome: ${userDoc['name']}');
      debugPrint('Email: ${userDoc['email']}');

      setState(() {
        userName = userDoc['name'] as String?;
        userEmail = userDoc['email'] as String?;
        photoUrl = userDoc.data().containsKey('logoUrl') ? userDoc['logoUrl'] : null;
      });
    }
  }

  Future<void> _carregarUnidades() async {
    try {
      if (_user == null) return;

      // 🔹 Recupera a empresaId do usuário logado
      DocumentSnapshot userDoc =
          await FirebaseFirestore.instance.collection('users').doc(_user!.uid).get();

      if (!userDoc.exists) return;

      String empresaId = userDoc['empresaId'];

      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('Empresas')
          .doc(empresaId)
          .collection('Unidades')
          .get();

      List<String> listaUnidades = snapshot.docs
          .map((doc) => (doc.data() as Map<String, dynamic>)['nome'].toString())
          .toList();

      setState(() {
        unidades = listaUnidades;
      });

      // 🔹 Print para debug
      print('Unidades carregadas da empresa $empresaId: $unidades');
    } catch (e) {
      print('Erro ao carregar unidades: $e');
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unidadeProvider = Provider.of<UnidadeProvider>(context);

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Container(
        padding: const EdgeInsets.all(0),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).colorScheme.primary.withOpacity(0.1),
              Theme.of(context).colorScheme.surface,
            ],
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---------------------------
              // Avatar + nome + email
              // ---------------------------
              Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    backgroundImage: photoUrl != null ? NetworkImage(photoUrl!) : null,
                    child: photoUrl == null
                        ? const Icon(Icons.person, color: Colors.white, size: 32)
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName ?? 'Usuário',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          userEmail ?? 'Email não encontrado',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withOpacity(0.85),
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ---------------------------
              // DROPDOWN DE UNIDADE
              // ---------------------------
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Selecione a Unidade',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.filter_list, color: Colors.white, size: 18),
                      const SizedBox(width: 8),

                      // 🔹 Se ainda não carregou, mostra “Carregando...”
                      if (unidades.isEmpty)
                        const Text(
                          "Carregando unidades...",
                          style: TextStyle(color: Colors.white70),
                        )
                      else
                        DropdownButton<String>(
                          dropdownColor: Colors.white,

                          // 🔹 Estilo dos itens DENTRO do menu
                          style: const TextStyle(color: Colors.black87, fontSize: 14),

                          value: unidadeProvider.unidadeSelecionada,

                          hint: const Text(
                            "Selecione a unidade",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),

                          icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                          underline: const SizedBox.shrink(),

                          items: unidades.map((String unidade) {
                            return DropdownMenuItem<String>(
                              value: unidade,
                              child: Text(
                                unidade,
                                style: const TextStyle(color: Colors.black),
                              ),
                            );
                          }).toList(),

                          // ✅ TEXTO SELECIONADO (AGORA BRANCO)
                          selectedItemBuilder: (BuildContext context) {
                            return unidades.map((String unidade) {
                              return Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  unidade,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              );
                            }).toList();
                          },

                          onChanged: (String? novaUnidade) {
                            if (novaUnidade != null) {
                              unidadeProvider.setUnidadeSelecionada(novaUnidade);
                              setState(() {});
                            }
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
