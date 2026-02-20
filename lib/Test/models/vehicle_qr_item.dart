import 'package:cloud_firestore/cloud_firestore.dart';

class VehicleQRCodeItem {
  final String id;
  final String placa;
  final String tipoVeiculo;
  final String unidade;
  final String marca;
  final String modelo;
  final String imageUrl;
  final String qrCodeUrl;
  final String deepLink;
  final String url; // separado do deepLink
  final DateTime createdAt;
  final Map<String, dynamic> qrPayload;
  final List<dynamic> checklist;

  VehicleQRCodeItem({
    required this.id,
    required this.placa,
    required this.tipoVeiculo,
    required this.unidade,
    required this.marca,
    required this.modelo,
    required this.imageUrl,
    required this.qrCodeUrl,
    required this.deepLink,
    required this.url,
    required this.createdAt,
    required this.qrPayload,
    required this.checklist,
  });

  /// 🔹 Factory segura para web e mobile
  factory VehicleQRCodeItem.fromJson(String id, Map json) {
    final Map<String, dynamic> data = Map<String, dynamic>.from(json); // força Map<String, dynamic>
    final Map<String, dynamic> payload = Map<String, dynamic>.from(data['qrPayload'] ?? {});

    String getField(String field) => data[field] ?? payload[field] ?? '';

    return VehicleQRCodeItem(
      id: id,
      placa: getField('placa'),
      tipoVeiculo: getField('tipoVeiculo'),
      unidade: getField('unidade'),
      marca: data['marca'] ?? '',
      modelo: data['modelo'] ?? '',
      imageUrl: getField('imageUrl'),
      qrCodeUrl: data['qrCodeUrl'] ?? '',
      deepLink: getField('deepLink') != '' ? getField('deepLink') : payload['url'] ?? '',
      url: data['url'] ?? payload['url'] ?? '',
      checklist: List<dynamic>.from(data['checklist'] ?? []),
      qrPayload: payload,
      createdAt: (data['createdAt'] is Timestamp)
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'placa': placa,
      'tipoVeiculo': tipoVeiculo,
      'unidade': unidade,
      'marca': marca,
      'modelo': modelo,
      'imageUrl': imageUrl,
      'qrCodeUrl': qrCodeUrl,
      'deepLink': deepLink,
      'url': url,
      'checklist': checklist,
      'qrPayload': qrPayload,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
