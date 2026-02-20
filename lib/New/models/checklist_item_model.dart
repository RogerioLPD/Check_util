import 'package:cloud_firestore/cloud_firestore.dart';

enum ChecklistStatus { none, conforme, naoConforme, inexistente, pendente }

class ChecklistItemModel {
  final String id;
  final int? number;
  final String item;
  final String title;
  final String description;
  final ChecklistStatus status;
  final String? comment;
  final String? photoPath;
  final String? imageUrl;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? checklistNome;
  final String? equipamento;
  final String? unidade;
  final String? tag;
  final String? agendamentoId;

  ChecklistItemModel({
    required this.id,
    this.number,
    this.item = '',
    this.title = '',
    this.description = '',
    this.status = ChecklistStatus.none,
    this.comment,
    this.photoPath,
    this.imageUrl,
    required this.createdAt,
    required this.updatedAt,
    this.checklistNome,
    this.equipamento,
    this.unidade,
    this.tag,
    this.agendamentoId,
  });

  // ---------------------------------------------------------
  // 🔹 Factory para itens vindos do Firestore (checklist finalizado)
  // ---------------------------------------------------------
  factory ChecklistItemModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return ChecklistItemModel(
      id: doc.id,
      number: data['number'],
      item: data['item'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      status: _parseStatus(data['status']),
      comment: data['comment'],
      photoPath: data['photoPath'],
      imageUrl: data['imageUrl'],
      checklistNome: data['checklistNome'],
      equipamento: data['equipamento'],
      unidade: data['unidade'],
      tag: data['tag'],
      agendamentoId: data['agendamentoId'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  // ---------------------------------------------------------
  // 🔹 Factory para itens vindos do ChecklistGlobal / VeiculosGlobal
  // ---------------------------------------------------------
  factory ChecklistItemModel.fromChecklistMap(Map<String, dynamic> data, int index) {
    dynamic rawTitulo = data['titulo'];
    dynamic rawDescricao = data['descricao'];

    String titulo = '';
    String descricao = '';

    // 🔹 Caso 1: já venha como Map
    if (rawTitulo is Map) {
      titulo = rawTitulo['titulo'] ?? '';
      descricao = rawTitulo['descricao'] ?? '';
    }

    // 🔹 Caso 2: venha como string "{titulo:'X', descricao:'Y'}"
    else if (rawTitulo is String && rawTitulo.contains('{') && rawTitulo.contains('}')) {
      final cleaned =
          rawTitulo.replaceAll('{', '').replaceAll('}', '').replaceAll('"', '').replaceAll("'", "");

      final parts = cleaned.split(',');

      for (var p in parts) {
        final kv = p.split(':');
        if (kv.length == 2) {
          final key = kv[0].trim();
          final value = kv[1].trim();

          if (key == 'titulo') titulo = value;
          if (key == 'descricao') descricao = value;
        }
      }
    }

    // 🔹 Caso 3: normal (string simples)
    else {
      titulo = rawTitulo?.toString() ?? '';
      descricao = rawDescricao?.toString() ?? '';
    }

    return ChecklistItemModel(
      id: index.toString(),
      number: index + 1,
      item: titulo,
      title: titulo,
      description: descricao,
      status: ChecklistStatus.none,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  // ---------------------------------------------------------
  // 🔹 Conversão para Firestore
  // ---------------------------------------------------------
  Map<String, dynamic> toMap() {
    return {
      'number': number,
      'item': item,
      'title': title,
      'description': description,
      'status': status.name,
      'comment': comment,
      'photoPath': photoPath,
      'imageUrl': imageUrl,
      'checklistNome': checklistNome,
      'equipamento': equipamento,
      'unidade': unidade,
      'tag': tag,
      'agendamentoId': agendamentoId,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  // ---------------------------------------------------------
  // 🔹 Conversão para JSON
  // ---------------------------------------------------------
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'number': number,
      'item': item,
      'title': title,
      'description': description,
      'status': status.name,
      'comment': comment,
      'photoPath': photoPath,
      'imageUrl': imageUrl,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'checklistNome': checklistNome,
      'equipamento': equipamento,
      'unidade': unidade,
      'tag': tag,
      'agendamentoId': agendamentoId,
    };
  }

  // ---------------------------------------------------------
  // 🔹 Criação a partir de JSON (cache local)
  // ---------------------------------------------------------
  factory ChecklistItemModel.fromJson(Map<String, dynamic> json) {
    return ChecklistItemModel(
      id: json['id'],
      number: json['number'],
      item: json['item'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      status: _parseStatus(json['status']),
      comment: json['comment'],
      photoPath: json['photoPath'],
      imageUrl: json['imageUrl'],
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] ?? '') ?? DateTime.now(),
      checklistNome: json['checklistNome'],
      equipamento: json['equipamento'],
      unidade: json['unidade'],
      tag: json['tag'],
      agendamentoId: json['agendamentoId'],
    );
  }

  // ---------------------------------------------------------
  // 🔹 copyWith
  // ---------------------------------------------------------
  ChecklistItemModel copyWith({
    String? id,
    int? number,
    String? item,
    String? title,
    String? description,
    ChecklistStatus? status,
    String? comment,
    String? photoPath,
    String? imageUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? checklistNome,
    String? equipamento,
    String? unidade,
    String? tag,
    String? agendamentoId,
  }) {
    return ChecklistItemModel(
      id: id ?? this.id,
      number: number ?? this.number,
      item: item ?? this.item,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      comment: comment ?? this.comment,
      photoPath: photoPath ?? this.photoPath,
      imageUrl: imageUrl ?? this.imageUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      checklistNome: checklistNome ?? this.checklistNome,
      equipamento: equipamento ?? this.equipamento,
      unidade: unidade ?? this.unidade,
      tag: tag ?? this.tag,
      agendamentoId: agendamentoId ?? this.agendamentoId,
    );
  }

  // ---------------------------------------------------------
  // 🔹 Converte texto em enum
  // ---------------------------------------------------------
  static ChecklistStatus _parseStatus(dynamic value) {
    if (value == null) return ChecklistStatus.none;

    switch (value.toString().toLowerCase()) {
      case 'conforme':
        return ChecklistStatus.conforme;
      case 'naoconforme':
      case 'não conforme':
        return ChecklistStatus.naoConforme;
      case 'inexistente':
        return ChecklistStatus.inexistente;
      case 'pendente':
        return ChecklistStatus.pendente;
      default:
        return ChecklistStatus.none;
    }
  }
}
