enum OccurrenceStatus { pendente, analisada, realizada }

class OccurrenceModel {
  final String id;
  final String ocorrencia; // título
  final String observacoes; // descrição
  final String imageUrl;
  final String nomeUsuario;
  final String unidade;
  final String? assinatura;
  final String? statusEquipamento;
  final bool ocorrenciaEmEquipamento;

  final String dataInicio;
  final String dataTermino;
  final String horaInicio;
  final String horaTermino;

  final String? vendaNumero; // <- ADICIONADO

  final OccurrenceStatus status;

  OccurrenceModel({
    required this.id,
    required this.ocorrencia,
    required this.observacoes,
    required this.imageUrl,
    required this.nomeUsuario,
    required this.unidade,
    required this.ocorrenciaEmEquipamento,
    required this.dataInicio,
    required this.dataTermino,
    required this.horaInicio,
    required this.horaTermino,
    required this.status,
    this.assinatura,
    this.statusEquipamento,
    this.vendaNumero, // <- ADICIONADO
  });

  factory OccurrenceModel.fromFirestore(Map<String, dynamic> json, String id) {
    return OccurrenceModel(
      id: id,
      ocorrencia: json['ocorrencia'] ?? '',
      observacoes: json['observacoes'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
      nomeUsuario: json['nomeUsuario'] ?? '',
      unidade: json['unidade'] ?? '',
      ocorrenciaEmEquipamento: json['ocorrenciaEmEquipamento'] ?? false,
      dataInicio: json['dataInicio'] ?? '',
      dataTermino: json['dataTermino'] ?? '',
      horaInicio: json['horaInicio'] ?? '',
      horaTermino: json['horaTermino'] ?? '',
      assinatura: json['assinatura'],
      statusEquipamento: json['statusEquipamento'],
      vendaNumero: json['_vendaNumero'], // <- CAMPO DO FIREBASE
      status: _statusFromString(json['status'] ?? ''),
    );
  }

  static OccurrenceStatus _statusFromString(String value) {
    switch (value.toLowerCase()) {
      case 'analisada':
        return OccurrenceStatus.analisada;
      case 'realizada':
        return OccurrenceStatus.realizada;
      default:
        return OccurrenceStatus.pendente;
    }
  }
}
