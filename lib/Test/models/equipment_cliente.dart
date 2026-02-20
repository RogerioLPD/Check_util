class Equipment {
  final String id;
  final String name;
  final String type;
  final String brand;
  final String model;
  final String tag;
  final String? imagePath;
  final String? imageBase64;
  final DateTime createdAt;
  final DateTime updatedAt;

  Equipment({
    required this.id,
    required this.name,
    required this.type,
    required this.brand,
    required this.model,
    required this.tag,
    this.imagePath,
    this.imageBase64,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type,
    'brand': brand,
    'model': model,
    'tag': tag,
    'imagePath': imagePath,
    'imageBase64': imageBase64,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Equipment.fromJson(Map<String, dynamic> json) => Equipment(
    id: json['id'] as String,
    name: json['name'] as String,
    type: json['type'] as String,
    brand: json['brand'] as String,
    model: json['model'] as String,
    tag: json['tag'] as String,
    imagePath: json['imagePath'] as String?,
    imageBase64: json['imageBase64'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );

  Equipment copyWith({
    String? id,
    String? name,
    String? type,
    String? brand,
    String? model,
    String? tag,
    String? imagePath,
    String? imageBase64,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Equipment(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    brand: brand ?? this.brand,
    model: model ?? this.model,
    tag: tag ?? this.tag,
    imagePath: imagePath ?? this.imagePath,
    imageBase64: imageBase64 ?? this.imageBase64,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}
