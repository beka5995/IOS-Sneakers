class NoteItem {
  final String id;
  final String title;
  final String dateText;
  final bool isCompleted;

  const NoteItem({
    required this.id,
    required this.title,
    required this.dateText,
    this.isCompleted = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'dateText': dateText,
    'isCompleted': isCompleted,
  };

  factory NoteItem.fromJson(Map<String, dynamic> json) {
    if (json['id'] is! String ||
        (json['id'] as String).isEmpty ||
        json['title'] is! String ||
        (json['title'] as String).trim().isEmpty) {
      throw const FormatException('Invalid note');
    }
    return NoteItem(
      id: json['id'] as String,
      title: json['title'] as String,
      dateText: json['dateText'] is String ? json['dateText'] as String : '',
      isCompleted: json['isCompleted'] is bool
          ? json['isCompleted'] as bool
          : false,
    );
  }

  NoteItem toggle() => NoteItem(
    id: id,
    title: title,
    dateText: dateText,
    isCompleted: !isCompleted,
  );
}
