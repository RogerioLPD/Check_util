import 'package:checkutil/Services/equipamentos.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../Services/relatorios_veiculos_provider.dart';

class ListVeiculosPage extends StatefulWidget {
  const ListVeiculosPage({super.key});

  @override
  State<ListVeiculosPage> createState() => _ListVeiculosPageState();
}

class _ListVeiculosPageState extends State<ListVeiculosPage> with TickerProviderStateMixin {
  late AnimationController _headerAnimController;
  late Animation<double> _headerSlideAnimation;
  late Animation<double> _headerFadeAnimation;

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadVeiculos();
  }

  void _setupAnimations() {
    _headerAnimController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _headerSlideAnimation = Tween<double>(begin: -50, end: 0)
        .animate(CurvedAnimation(parent: _headerAnimController, curve: Curves.easeOutCubic));

    _headerFadeAnimation = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _headerAnimController, curve: Curves.easeIn));

    _headerAnimController.forward();
  }

  Future<void> _loadVeiculos() async {
    setState(() => _isLoading = true);

    final unidade = Provider.of<UnidadeProvider>(context, listen: false).unidadeSelecionada;

    if (unidade == null) {
      debugPrint("Nenhuma unidade selecionada.");
      return;
    }
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    final empresaId = userDoc.data()?['empresaId'];

    if (empresaId == null) return;

    await Provider.of<RelatoriosVeiculosProvider>(context, listen: false)
        .listarVeiculos(empresaId, unidade);

    setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _headerAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgGradient = isDark
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1E1E1E), Color(0xFF2D3436)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF8F9FA), Color(0xFFE9ECEF)],
          );

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: bgGradient),
        child: SafeArea(
          child: Column(
            children: [
              AnimatedBuilder(
                animation: _headerAnimController,
                builder: (context, child) => Transform.translate(
                  offset: Offset(0, _headerSlideAnimation.value),
                  child: Opacity(opacity: _headerFadeAnimation.value, child: child),
                ),
                child: _buildHeader(isDark),
              ),
              Expanded(
                child: _isLoading ? _buildLoadingState() : _buildList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    final provider = Provider.of<RelatoriosVeiculosProvider>(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 20),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF0984E3), Color(0xFF74B9FF)]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.directions_car_filled_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Veículos Cadastrados',
                  style: GoogleFonts.poppins(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF2D3436),
                  ),
                ),
                Text(
                  '${provider.veiculos.length} veículos encontrados',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: isDark ? Colors.grey[400] : Colors.grey[700],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 28),
            onPressed: _loadVeiculos,
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  Widget _buildList() {
    final provider = Provider.of<RelatoriosVeiculosProvider>(context);

    if (provider.veiculos.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.directions_car_filled_rounded, size: 80, color: Colors.grey),
            const SizedBox(height: 20),
            Text(
              'Nenhum veículo encontrado',
              style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      itemCount: provider.veiculos.length,
      itemBuilder: (context, index) {
        final v = provider.veiculos[index];

        return _vehicleCard(v);
      },
    );
  }

  Widget _vehicleCard(Map<String, dynamic> v) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [Color(0xFF6C5CE7), Color(0xFFA29BFE)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [
          // FOTO DO VEÍCULO
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: v["imageUrl"] != null && v["imageUrl"] != ""
                ? Image.network(
                    v["imageUrl"],
                    width: 90,
                    height: 90,
                    fit: BoxFit.cover,
                  )
                : Container(
                    width: 90,
                    height: 90,
                    color: Colors.black12,
                    child: const Icon(Icons.car_crash_outlined, size: 40),
                  ),
          ),

          const SizedBox(width: 16),

          // INFORMAÇÕES
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  v["placa"] ?? "Placa desconhecida",
                  style: GoogleFonts.poppins(
                      fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  "${v['marca']} • ${v['modelo']}",
                  style: GoogleFonts.inter(fontSize: 15, color: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  "Unidade: ${v['unidade'] ?? 'N/A'}",
                  style: GoogleFonts.inter(fontSize: 13, color: Colors.white70),
                ),
                Text(
                  "Tipo: ${v['tipoVeiculo'] ?? 'N/A'}",
                  style: GoogleFonts.inter(fontSize: 13, color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
