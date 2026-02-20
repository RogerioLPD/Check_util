import 'package:cloud_firestore/cloud_firestore.dart';

/// Enum opcional caso você queira status do local futuramente
enum LocalStatus { pendente, realizado }

class LocalQRCodeItem {
  final String id;
  final String nomeLocal;
  final String unidade;
  final String qrCodeUrl;
  final String deepLink;
  final DateTime createdAt;

  /// Checklist como lista de Map tipado
  final List<Map<String, String>> checklist;

  /// Status opcional
  final LocalStatus status;

  LocalQRCodeItem({
    required this.id,
    required this.nomeLocal,
    required this.unidade,
    required this.qrCodeUrl,
    required this.deepLink,
    required this.createdAt,
    required this.checklist,
    this.status = LocalStatus.pendente,
  });

  /// Getters úteis (igual Equipment)
  bool get isRealizado => status == LocalStatus.realizado;
  bool get isPendente => status == LocalStatus.pendente;

  /// ✅ Firestore → Model
  factory LocalQRCodeItem.fromJson(String id, Map<String, dynamic> json) {
    final qrPayload = json['qrPayload'] ?? {};

    return LocalQRCodeItem(
      id: id,
      nomeLocal: json['nomeLocal'] ?? '',
      unidade: qrPayload['unidade'] ?? json['unidade'] ?? '',
      qrCodeUrl: json['qrCodeUrl'] ?? '',
      deepLink: json['deepLink'] ?? json['url'] ?? '',

      /// Checklist compatível com array do Firestore
      checklist: (json['checklist'] as List<dynamic>? ?? [])
          .map((item) => {
                'titulo': item['titulo']?.toString() ?? '',
                'descricao': item['descricao']?.toString() ?? '',
              })
          .toList(),

      /// Status enum
      status: LocalStatus.values.firstWhere(
        (e) => e.name == (json['status'] ?? 'pendente'),
        orElse: () => LocalStatus.pendente,
      ),

      /// Datas
      createdAt: (json['createdAt'] is Timestamp)
          ? (json['createdAt'] as Timestamp).toDate()
          : DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
    );
  }

  /// ✅ Model → Firestore
  Map<String, dynamic> toJson() => {
        'nomeLocal': nomeLocal,
        'unidade': unidade,
        'qrCodeUrl': qrCodeUrl,
        'deepLink': deepLink,

        /// Checklist salvo como array de maps
        'checklist': checklist,

        /// Enum salvo como string
        'status': status.name,

        /// Timestamp Firestore
        'createdAt': Timestamp.fromDate(createdAt),
      };

  /// CopyWith padrão Equipment
  LocalQRCodeItem copyWith({
    String? id,
    String? nomeLocal,
    String? unidade,
    String? qrCodeUrl,
    String? deepLink,
    DateTime? createdAt,
    List<Map<String, String>>? checklist,
    LocalStatus? status,
  }) {
    return LocalQRCodeItem(
      id: id ?? this.id,
      nomeLocal: nomeLocal ?? this.nomeLocal,
      unidade: unidade ?? this.unidade,
      qrCodeUrl: qrCodeUrl ?? this.qrCodeUrl,
      deepLink: deepLink ?? this.deepLink,
      createdAt: createdAt ?? this.createdAt,
      checklist: checklist ?? this.checklist,
      status: status ?? this.status,
    );
  }
}
