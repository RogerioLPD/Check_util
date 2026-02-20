class Vehicle {
  final String id;
  final String plate;
  final String brand;
  final String model;
  final int year;
  final String? imagePath;
  final String? imageBase64;
  final DateTime createdAt;
  final DateTime updatedAt;

  Vehicle({
    required this.id,
    required this.plate,
    required this.brand,
    required this.model,
    required this.year,
    this.imagePath,
    this.imageBase64,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'plate': plate,
    'brand': brand,
    'model': model,
    'year': year,
    'imagePath': imagePath,
    'imageBase64': imageBase64,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Vehicle.fromJson(Map<String, dynamic> json) => Vehicle(
    id: json['id'] as String,
    plate: json['plate'] as String,
    brand: json['brand'] as String,
    model: json['model'] as String,
    year: json['year'] as int,
    imagePath: json['imagePath'] as String?,
    imageBase64: json['imageBase64'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );

  Vehicle copyWith({
    String? id,
    String? plate,
    String? brand,
    String? model,
    int? year,
    String? imagePath,
    String? imageBase64,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => Vehicle(
    id: id ?? this.id,
    plate: plate ?? this.plate,
    brand: brand ?? this.brand,
    model: model ?? this.model,
    year: year ?? this.year,
    imagePath: imagePath ?? this.imagePath,
    imageBase64: imageBase64 ?? this.imageBase64,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}
