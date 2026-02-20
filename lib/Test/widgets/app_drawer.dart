import 'dart:ui';

import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Login/login.dart';
import 'package:checkutil/Services/equipamentos.dart';
import 'package:checkutil/Test/screens/equipment_form_page.dart';
import 'package:checkutil/Test/screens/vehicle_form_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AppDrawer extends StatefulWidget {
  const AppDrawer({super.key});

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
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
                          icon: Icons.precision_manufacturing,
                          title: 'Cadastro de Equipamentos',
                          color: Theme.of(context).colorScheme.primary,
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const EquipmentFormPage()),
                            );
                          },
                        ),
                        _DrawerItem(
                          icon: Icons.directions_car,
                          title: 'Cadastro de Veículos',
                          color: Theme.of(context).colorScheme.primary,
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const VehicleFormPage()),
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

  String? userName;
  String? userEmail;
  String? photoUrl;

  List<String> unidades = [];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

    _fetchUserData();
    _fetchUnidades();
  }

  Future<void> _fetchUserData() async {
    User? user = _auth.currentUser;
    if (user != null) {
      DocumentSnapshot userDoc = await _firestore.collection('users').doc(user.uid).get();
      if (userDoc.exists) {
        setState(() {
          userName = userDoc['name'];
          userEmail = userDoc['email'];
          photoUrl = userDoc['logoUrl'];
        });
      }
    }
  }

  Future<void> _fetchUnidades() async {
    QuerySnapshot snap = await _firestore.collection('Unidades').get();

    final lista = snap.docs.map((doc) => doc['nome'].toString()).toList();

    setState(() {
      unidades = lista;
    });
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
                        ? const Icon(Icons.person, color: LightModeColors.lightPrimary, size: 32)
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
                  if (unidadeProvider.unidadeSelecionada == null)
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
                      if (unidades.isEmpty)
                        const Text(
                          "Carregando unidades...",
                          style: TextStyle(color: Colors.white70),
                        )
                      else
                        DropdownButton<String>(
                          dropdownColor: Colors.white,
                          style: const TextStyle(color: Color(0xFF37474F), fontSize: 14),
                          value: unidadeProvider.unidadeSelecionada ??
                              (unidades.isNotEmpty ? unidades.first : null),
                          hint: Text(
                            "Selecione a unidade",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          icon: const SizedBox.shrink(),
                          underline: const SizedBox.shrink(),
                          items: unidades.map((String unidade) {
                            return DropdownMenuItem<String>(
                              value: unidade,
                              child: Text(
                                unidade,
                                style: const TextStyle(color: Colors.black, fontSize: 14),
                              ),
                            );
                          }).toList(),
                          selectedItemBuilder: (BuildContext context) {
                            return unidades.map((String unidade) {
                              return Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  "Unidade",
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
