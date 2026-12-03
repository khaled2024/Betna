class HomeNote {
  const HomeNote({required this.id, required this.text, required this.createdAt, this.done = false});

  final String id;
  final String text;
  final DateTime createdAt;
  final bool done;

  Map<String, dynamic> toJson() => {'id': id, 'text': text, 'createdAt': createdAt.toIso8601String(), 'done': done};

  factory HomeNote.fromJson(Map<String, dynamic> j) => HomeNote(
    id: j['id'] as String,
    text: j['text'] as String,
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
    done: j['done'] as bool? ?? false,
  );
}
