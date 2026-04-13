class Task {
  int? id;
  String title;
  String description;
  bool synced;

  Task({
    this.id,
    required this.title,
    required this.description,
    this.synced = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'synced': synced ? 1 : 0,
    };
  }
}