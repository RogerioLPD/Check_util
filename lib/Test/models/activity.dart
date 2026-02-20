enum ActivityStatus { pending, inProgress, completed, overdue }

enum ActivityPriority { low, medium, high, critical }

class Activity {
  final String id;
  final String title;
  final String description;
  final ActivityStatus status;
  final ActivityPriority priority;
  final String assignedTo;
  final DateTime dueDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? location;
  final String category;

  Activity({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    required this.assignedTo,
    required this.dueDate,
    required this.createdAt,
    required this.updatedAt,
    this.location,
    required this.category,
  });

  bool get isOverdue => DateTime.now().isAfter(dueDate) && status != ActivityStatus.completed;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'status': status.name,
    'priority': priority.name,
    'assignedTo': assignedTo,
    'dueDate': dueDate.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'location': location,
    'category': category,
  };

  factory Activity.fromJson(Map<String, dynamic> json) => Activity(
    id: json['id'],
    title: json['title'],
    description: json['description'],
    status: ActivityStatus.values.firstWhere((e) => e.name == json['status']),
    priority: ActivityPriority.values.firstWhere((e) => e.name == json['priority']),
    assignedTo: json['assignedTo'],
    dueDate: DateTime.parse(json['dueDate']),
    createdAt: DateTime.parse(json['createdAt']),
    updatedAt: DateTime.parse(json['updatedAt']),
    location: json['location'],
    category: json['category'],
  );

  Activity copyWith({
    String? id,
    String? title,
    String? description,
    ActivityStatus? status,
    ActivityPriority? priority,
    String? assignedTo,
    DateTime? dueDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? location,
    String? category,
  }) => Activity(
    id: id ?? this.id,
    title: title ?? this.title,
    description: description ?? this.description,
    status: status ?? this.status,
    priority: priority ?? this.priority,
    assignedTo: assignedTo ?? this.assignedTo,
    dueDate: dueDate ?? this.dueDate,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    location: location ?? this.location,
    category: category ?? this.category,
  );
}
