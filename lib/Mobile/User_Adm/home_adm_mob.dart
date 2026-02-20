import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Mobile/User_Adm/drawer_adm.dart';
import 'package:checkutil/Mobile/User_Adm/home_cadastros.dart';
import 'package:checkutil/Mobile/User_Adm/scaffold_adm.dart';
import 'package:checkutil/New/models/user_model.dart';
import 'package:checkutil/Pages/perfil_user.dart';
import 'package:checkutil/Services/equipamentos.dart';
import 'package:checkutil/Test/screens/home_page.dart';
import 'package:checkutil/Web/Veiculos/painel_veiculos.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class HomeAdmMob extends StatefulWidget {
  const HomeAdmMob({super.key});

  @override
  State<HomeAdmMob> createState() => _HomeAdmMobState();
}

class _HomeAdmMobState extends State<HomeAdmMob> with TickerProviderStateMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final User? _user = FirebaseAuth.instance.currentUser;

  late UserModel _safeUser;
  int _selectedIndex = 0;
  late AnimationController _fabController;

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();

    _safeUser = UserModel(
      id: 'guest',
      name: 'Usuário',
      email: 'usuario@checkutil.com',
      logoUrl: '',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _fabController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    /// 🔒 CRIA AS TELAS UMA ÚNICA VEZ
    _screens = const [
      DashboardContent(),
      HomeCadastrosMobile(),
      PainelVeiculos(),
      PerfilUser(),
    ];

    _fetchUserData();
  }

  @override
  void dispose() {
    _fabController.dispose();
    super.dispose();
  }

  Future<void> _fetchUserData() async {
    if (_user == null) return;

    final query =
        await _firestore.collection('users').where('uid', isEqualTo: _user!.uid).limit(1).get();

    if (query.docs.isNotEmpty && mounted) {
      final data = query.docs.first.data();
      setState(() {
        _safeUser = UserModel(
          id: query.docs.first.id,
          name: data['name'] ?? 'Usuário',
          email: data['email'] ?? '',
          logoUrl: data['logoUrl'] ?? '',
          createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        );
      });
    }
  }

  void _onItemTapped(int index) {
    setState(() => _selectedIndex = index);
    _fabController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [Color(0xFF0F172A), Color(0xFF1E293B)]
                    : const [Color(0xFFF8FAFC), Color(0xFFFFFFFF)],
              ),
            ),
          ),
        ),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: _buildSafeAppBar(context, isDark),
          drawer: CustomDrawer(
            user: _safeUser,
            selectedIndex: _selectedIndex,
            onItemTapped: _onItemTapped,
          ),

          /// ✅ SEM REBUILD / SEM FLICKER
          body: IndexedStack(
            index: _selectedIndex,
            children: _screens,
          ),

          bottomNavigationBar: GlassTabBar(
            selectedIndex: _selectedIndex,
            onTabSelected: _onItemTapped,
          ),
          floatingActionButton: ScaleTransition(
            scale: Tween<double>(begin: 0, end: 1).animate(
              CurvedAnimation(
                parent: _fabController,
                curve: Curves.elasticOut,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ───────────────── SAFE APPBAR ─────────────────

  PreferredSizeWidget _buildSafeAppBar(BuildContext context, bool isDark) {
    return AppBar(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      elevation: 0,
      leading: Builder(
        builder: (context) => IconButton(
          icon: Icon(
            Icons.menu_rounded,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.auto_awesome,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Check Util',
            style: context.textStyles.titleLarge?.bold,
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.notifications_outlined),
          onPressed: () {},
        ),
        IconButton(
          icon: const Icon(Icons.search),
          onPressed: () {},
        ),
      ],
    );
  }
}
