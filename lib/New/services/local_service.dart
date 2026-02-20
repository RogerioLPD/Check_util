import 'dart:convert';
import 'dart:typed_data';

import 'package:checkutil/New/models/checklist_item_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChecklistLocalService {
  // ============================================================
  // 🔑 Cache Key
  // ============================================================
  String _cacheKey(String nomeLocal) => "checklist_local_cache_$nomeLocal";

  // ============================================================
  // ✅ BUSCAR ITENS DO LOCAL
  // ============================================================
  Future<List<ChecklistItemModel>> getChecklistItems(
    String unidade,
    String nomeLocal,
  ) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("Usuário não autenticado");

      // empresaId
      final userDoc = await FirebaseFirestore.instance.collection("users").doc(user.uid).get();

      final empresaId = userDoc.data()?["empresaId"];

      if (empresaId == null || empresaId.isEmpty) {
        throw Exception("empresaId inválido");
      }

      print("✅ Buscando checklist Local...");
      print("empresaId: $empresaId");
      print("unidade: $unidade");
      print("nomeLocal: $nomeLocal");

      // ============================================================
      // 🔥 BUSCA LOCAL
      // ============================================================
      final query = await FirebaseFirestore.instance
          .collection("Empresas")
          .doc(empresaId)
          .collection("Locais")
          .where("unidade", isEqualTo: unidade)
          .where("nomeLocal", isEqualTo: nomeLocal)
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        print("⚠️ Local não encontrado → carregando cache...");
        return await _loadFromCache(nomeLocal);
      }

      final data = query.docs.first.data();

      if (data["checklist"] == null || data["checklist"] is! List) {
        print("⚠️ Checklist vazio ou inválido");
        return [];
      }

      final rawList = data["checklist"] as List;

      final items = rawList.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value as Map<String, dynamic>;

        return ChecklistItemModel(
          id: "${index + 1}",
          number: index + 1,
          title: item["titulo"] ?? "Item ${index + 1}",
          description: item["descricao"] ?? "",
          status: ChecklistStatus.none,
          comment: "",
          photoPath: null,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
      }).toList();

      // Cache offline
      await _saveToCache(nomeLocal, items);

      print("✅ Checklist carregado com ${items.length} itens");

      return items;
    } catch (e) {
      print("❌ Erro ao carregar checklist Local: $e");
      return await _loadFromCache(nomeLocal);
    }
  }

  // ============================================================
  // ✅ UPDATE STATUS (CACHE)
  // ============================================================
  Future<void> updateItemStatus(
    String nomeLocal,
    String itemId,
    ChecklistStatus status, {
    String? comment,
    String? photoPath,
  }) async {
    final items = await _loadFromCache(nomeLocal);

    final index = items.indexWhere((i) => i.id == itemId);
    if (index == -1) return;

    items[index] = items[index].copyWith(
      status: status,
      comment: comment,
      photoPath: photoPath,
      updatedAt: DateTime.now(),
    );

    await _saveToCache(nomeLocal, items);
  }

  // ============================================================
  // ✅ PROGRESSO
  // ============================================================
  Future<double> getProgress(String nomeLocal) async {
    final items = await _loadFromCache(nomeLocal);

    if (items.isEmpty) return 0;

    final done = items.where((i) => i.status != ChecklistStatus.none).length;

    return done / items.length;
  }

  // ============================================================
  // ✅ COMPLETO?
  // ============================================================
  Future<bool> isComplete(String nomeLocal) async {
    return (await getProgress(nomeLocal)) >= 1.0;
  }

  // ============================================================
  // ✅ FINALIZA CHECKLIST LOCAL (IGUAL VEÍCULO)
  // ============================================================
  Future<void> finalizeChecklist({
    required String unidade,
    required String nomeLocal,
    required List<ChecklistItemModel> items,
    required Uint8List? assinatura,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("Usuário não autenticado");

      final userDoc = await FirebaseFirestore.instance.collection("users").doc(user.uid).get();

      final empresaId = userDoc.data()?["empresaId"];
      if (empresaId == null || empresaId.isEmpty) {
        throw Exception("empresaId inválido");
      }

      // ============================================================
      // ✅ Upload assinatura no Storage
      // ============================================================
      String? assinaturaUrl;

      if (assinatura != null) {
        final ref = FirebaseStorage.instance.ref(
          "assinaturas_locais/$nomeLocal-${DateTime.now().millisecondsSinceEpoch}.png",
        );

        await ref.putData(
          assinatura,
          SettableMetadata(contentType: "image/png"),
        );

        assinaturaUrl = await ref.getDownloadURL();
      }

      // ============================================================
      // ✅ Salvar checklist finalizado no Firestore
      // ============================================================
      await FirebaseFirestore.instance
          .collection("Empresas")
          .doc(empresaId)
          .collection("Locais_finalizados")
          .add({
        "nomeLocal": nomeLocal,
        "unidade": unidade,
        "finalizadoEm": Timestamp.now(),
        "usuario": user.email ?? "",
        "assinaturaUrl": assinaturaUrl,
        "itens": items.map((e) => e.toJson()).toList(),
      });

      print("✅ Checklist Local finalizado com assinatura!");

      // ============================================================
      // ✅ Manter cache ou limpar (opcional)
      // ============================================================
      // await clearCache(nomeLocal);
    } catch (e) {
      print("❌ Erro ao finalizar checklist local: $e");
      rethrow;
    }
  }

  // ============================================================
  // 💾 CACHE SAVE
  // ============================================================
  Future<void> _saveToCache(
    String nomeLocal,
    List<ChecklistItemModel> items,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    final jsonList = items.map((e) => e.toJson()).toList();

    await prefs.setString(
      _cacheKey(nomeLocal),
      json.encode(jsonList),
    );
  }

  // ============================================================
  // 📦 CACHE LOAD
  // ============================================================
  Future<List<ChecklistItemModel>> _loadFromCache(String nomeLocal) async {
    final prefs = await SharedPreferences.getInstance();

    final raw = prefs.getString(_cacheKey(nomeLocal));
    if (raw == null) return [];

    final decoded = json.decode(raw) as List;

    return decoded.map((e) {
      return ChecklistItemModel.fromJson(e);
    }).toList();
  }
}
