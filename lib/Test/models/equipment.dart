enum EquipmentStatus { operational, maintenance, nonCompliant, outOfService }

class Equipment {
  final String id;
  final String name;
  final String type;
  final String location;
  final EquipmentStatus status;
  final DateTime lastMaintenanceDate;
  final DateTime nextMaintenanceDate;
  final String? serialNumber;
  final String? manufacturer;
  final DateTime createdAt;
  final DateTime updatedAt;

  Equipment({
    required this.id,
    required this.name,
    required this.type,
    required this.location,
    required this.status,
    required this.lastMaintenanceDate,
    required this.nextMaintenanceDate,
    this.serialNumber,
    this.manufacturer,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isNonCompliant => status == EquipmentStatus.nonCompliant;
  bool get needsMaintenance => DateTime.now().isAfter(nextMaintenanceDate);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type,
    'location': location,
    'status': status.name,
    'lastMaintenanceDate': lastMaintenanceDate.toIso8601String(),
    'nextMaintenanceDate': nextMaintenanceDate.toIso8601String(),
    'serialNumber': serialNumber,
    'manufacturer': manufacturer,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Equipment.fromJson(Map<String, dynamic> json) => Equipment(
    id: json['id'],
    name: json['name'],
    type: json['type'],
    location: json['location'],
    status: EquipmentStatus.values.firstWhere((e) => e.name == json['status']),
    lastMaintenanceDate: DateTime.parse(json['lastMaintenanceDate']),
    nextMaintenanceDate: DateTime.parse(json['nextMaintenanceDate']),
    serialNumber: json['serialNumber'],
    manufacturer: json['manufacturer'],
    createdAt: DateTime.parse(json['createdAt']),
    updatedAt: DateTime.parse(json['updatedAt']),
  );

  Equipment copyWith({
    String? id,
    String? name,
    String? type,
    String? location,
    EquipmentStatus? status,
    DateTime? lastMaintenanceDate,
    DateTime? nextMaintenanceDate,
    String? serialNumber,
    String? manufacturer,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Equipment(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    location: location ?? this.location,
    status: status ?? this.status,
    lastMaintenanceDate: lastMaintenanceDate ?? this.lastMaintenanceDate,
    nextMaintenanceDate: nextMaintenanceDate ?? this.nextMaintenanceDate,
    serialNumber: serialNumber ?? this.serialNumber,
    manufacturer: manufacturer ?? this.manufacturer,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}
