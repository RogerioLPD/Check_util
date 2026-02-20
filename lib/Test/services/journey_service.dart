import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class JourneyService {
  final _db = FirebaseFirestore.instance;

  // =========================================================
  // 🔹 UPLOAD DE FOTO (BYTES → STORAGE → URL)
  // =========================================================
  Future<String> uploadJourneyPhoto({
    required String empresaId,
    required String userId,
    required Uint8List bytes,
    required String tipo, // start | end
  }) async {
    final ref = FirebaseStorage.instance
        .ref()
        .child('jornadas')
        .child(empresaId)
        .child(userId)
        .child('${tipo}_${DateTime.now().millisecondsSinceEpoch}.jpg');

    await ref.putData(
      bytes,
      SettableMetadata(contentType: 'image/jpeg'),
    );

    return ref.getDownloadURL();
  }

  // =========================================================
  // 🔹 PEGAR EMPRESA ID DO USUÁRIO
  // =========================================================
  Future<String> _getEmpresaId() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception("Usuário não logado");

    final userDoc = await _db.collection("users").doc(user.uid).get();
    final empresaId = userDoc.data()?['empresaId']?.toString().trim();

    if (empresaId == null || empresaId.isEmpty) {
      throw Exception("empresaId inválido no usuário");
    }

    return empresaId;
  }

  // =========================================================
  // 🔥 SALVAR JORNADA ATIVA AO INICIAR
  // =========================================================
  Future<String> saveActiveJourney({
    required JourneyState journey,
    required String placa,
    required String tipoVeiculo,
    required String unidade,
    required Uint8List startPhotoBytes,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception("Usuário não logado");

    final empresaId = await _getEmpresaId();

    // Upload da foto inicial
    final startPhotoUrl = await uploadJourneyPhoto(
      empresaId: empresaId,
      userId: user.uid,
      bytes: startPhotoBytes,
      tipo: "start",
    );

    // Criar documento ativo no Firestore
    final docRef = await _db.collection("Empresas").doc(empresaId).collection("Jornadas").add({
      "status": "in_progress",
      "placa": placa,
      "tipoVeiculo": tipoVeiculo,
      "unidade": unidade,
      "userId": user.uid,
      "userName": user.displayName,
      "userEmail": user.email,
      "startKm": journey.startKm,
      "startAt": Timestamp.fromDate(journey.startAt!),
      "startPhotoUrl": startPhotoUrl,
      "createdAt": FieldValue.serverTimestamp(),
    });

    return docRef.id;
  }

  // =========================================================
  // 🔥 FINALIZAR JORNADA EXISTENTE
  // =========================================================
  Future<void> finishJourney({
    required String jornadaId,
    required JourneyState journey,
    required Uint8List endPhotoBytes,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception("Usuário não logado");

    final empresaId = await _getEmpresaId();

    // Upload da foto final
    final endPhotoUrl = await uploadJourneyPhoto(
      empresaId: empresaId,
      userId: user.uid,
      bytes: endPhotoBytes,
      tipo: "end",
    );

    final distance = (journey.startKm != null && journey.endKm != null)
        ? journey.endKm! - journey.startKm!
        : null;

    // Atualizar jornada existente
    await _db.collection("Empresas").doc(empresaId).collection("Jornadas").doc(jornadaId).update({
      "status": "finalizada",
      "endKm": journey.endKm,
      "endAt": Timestamp.fromDate(journey.endAt!),
      "distance": distance,
      "endPhotoUrl": endPhotoUrl,
      "finishedAt": FieldValue.serverTimestamp(),
    });
  }

  // =========================================================
  // 🔹 ESTADO TEMPORÁRIO LOCAL
  // =========================================================
  Future<void> setTempState(JourneyState state, String jornadaId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await _db.collection("users").doc(user.uid).collection("JornadaTemp").doc("state").set({
      "status": state.status,
      "startKm": state.startKm,
      "startAt": state.startAt?.toIso8601String(),
      "jornadaId": jornadaId,
    });
  }

  Future<Map<String, dynamic>?> getTempState() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    final doc =
        await _db.collection("users").doc(user.uid).collection("JornadaTemp").doc("state").get();

    return doc.data();
  }

  Future<void> clearTemp() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await _db.collection("users").doc(user.uid).collection("JornadaTemp").doc("state").delete();
  }
}

// =========================================================
// MODEL
// =========================================================
class JourneyState {
  final String status;
  final int? startKm;
  final int? endKm;
  final DateTime? startAt;
  final DateTime? endAt;

  JourneyState({
    required this.status,
    this.startKm,
    this.endKm,
    this.startAt,
    this.endAt,
  });
}
