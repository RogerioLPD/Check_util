import 'dart:ui';
import 'package:checkutil/Componentes/colors.dart';
import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Componentes/tipografia.dart';
import 'package:checkutil/Login/login.dart';
import 'package:checkutil/New/models/user_model.dart';
import 'package:checkutil/Services/equipamentos.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

class CustomDrawer extends StatefulWidget {
  final UserModel user;
  final int selectedIndex;
  final Function(int) onItemTapped;

  const CustomDrawer({
    super.key,
    required this.user,
    required this.selectedIndex,
    required this.onItemTapped,
  });

  @override
  State<CustomDrawer> createState() => _CustomDrawerState();
}

class _CustomDrawerState extends State<CustomDrawer> {
  final User? _user = FirebaseAuth.instance.currentUser;
  Map<String, dynamic>? unidadePrincipal;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? unidadeSelecionada;
  List<String> unidades = [];
  String? userName;
  String? userEmail;
  String? photoUrl;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
    _carregarUnidades();
  }

  Future<void> _logout(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const LoginPage(
            placa: '',
            unidade: '', // Provide appropriate value here
            tipoVeiculo: '', tag: '', agendamentoId: '', // Provide appropriate value here
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao fazer logout: $e')));
    }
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
  Widget build(BuildContext context) {
    final menuItems = [
      {'icon': Icons.dashboard_outlined, 'selectedIcon': Icons.dashboard, 'label': 'Dashboard'},
      {
        'icon': Icons.app_registration,
        'selectedIcon': Icons.app_registration,
        'label': 'Cadastros'
      },
      {
        'icon': Icons.directions_car_outlined,
        'selectedIcon': Icons.directions_car,
        'label': 'Veículos'
      },
      {'icon': Icons.person_2_outlined, 'selectedIcon': Icons.person, 'label': 'Perfil'},
    ];

    return Drawer(
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: menuItems.length,
              itemBuilder: (context, index) {
                final item = menuItems[index];
                final isSelected = widget.selectedIndex == index;

                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: InkWell(
                    onTap: () {
                      widget.onItemTapped(index);
                      Navigator.pop(context);
                    },
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        gradient: isSelected
                            ? LinearGradient(
                                colors: [
                                  Theme.of(context).colorScheme.primary,
                                  Theme.of(context).colorScheme.secondary,
                                ],
                              )
                            : null,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isSelected
                                ? item['selectedIcon'] as IconData
                                : item['icon'] as IconData,
                            color: isSelected
                                ? Colors.white
                                : Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Text(
                            item['label'] as String,
                            style: context.textStyles.bodyLarge?.semiBold.withColor(
                              isSelected ? Colors.white : Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          _buildFooter(context),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final unidadeProvider = Provider.of<UnidadeProvider>(context);

    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + AppSpacing.md,
        bottom: AppSpacing.lg,
        left: AppSpacing.md,
        right: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.primary,
            Theme.of(context).colorScheme.secondary,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.white,
            backgroundImage: photoUrl != null ? NetworkImage(photoUrl!) : null,
            child:
                photoUrl == null ? const Icon(Icons.person, color: Colors.white, size: 32) : null,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            userName ?? '',
            style: context.textStyles.titleLarge?.bold.withColor(Colors.white),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            userEmail ?? '',
            style: context.textStyles.bodyMedium?.withColor(
              Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 10),
          Divider(color: drawerTextColor),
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
    );
  }

  Widget _buildFooter(BuildContext context) {
    return InkWell(
      onTap: () => _logout(context),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: AppSpacing.paddingMd,
        child: Row(
          children: [
            Icon(
              Icons.logout_outlined,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'Sair',
              style: context.textStyles.bodyLarge?.semiBold.withColor(
                Theme.of(context).colorScheme.error,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
