import 'package:cloud_firestore/cloud_firestore.dart';

class QRCodeItem {
  final String id;
  final String imageUrl;
  final String tag;
  final String local;
  final String equipmentType;
  final DateTime createdAt;
  final DateTime updatedAt;

  QRCodeItem({
    required this.id,
    required this.imageUrl,
    required this.tag,
    required this.local,
    required this.equipmentType,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
    'imageUrl': imageUrl,
    'tag': tag,
    'nomeLocal': local,
    'tipoEquipamento': equipmentType,
    'createdAt': Timestamp.fromDate(createdAt),
    'updatedAt': Timestamp.fromDate(updatedAt),
  };

  factory QRCodeItem.fromJson(Map<String, dynamic> json) => QRCodeItem(
    id: json['id'] ?? '',
    imageUrl: json['imageUrl'] ?? '',
    tag: json['tag'] ?? '',
    local: json['nomeLocal'] ?? '',
    equipmentType: json['tipoEquipamento'] ?? '',
    createdAt: (json['createdAt'] is Timestamp)
        ? (json['createdAt'] as Timestamp).toDate()
        : DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
    updatedAt: (json['updatedAt'] is Timestamp)
        ? (json['updatedAt'] as Timestamp).toDate()
        : DateTime.tryParse(json['updatedAt'] ?? '') ?? DateTime.now(),
  );

  QRCodeItem copyWith({
    String? id,
    String? imageUrl,
    String? tag,
    String? local,
    String? equipmentType,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => QRCodeItem(
    id: id ?? this.id,
    imageUrl: imageUrl ?? this.imageUrl,
    tag: tag ?? this.tag,
    local: local ?? this.local,
    equipmentType: equipmentType ?? this.equipmentType,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}
