/// Bộ từ vựng (ví dụ: IELTS, TOEIC, Giao tiếp hằng ngày).
class Deck {
  const Deck({
    this.id,
    required this.name,
    this.description = '',
    this.colorIndex = 0,
    this.language = 'en-US',
    this.groupName = '',
    required this.createdAt,
    this.wordCount = 0,
  });

  final int? id;
  final String name;
  final String description;
  final int colorIndex;
  final String language;

  /// Nhóm lớn chứa bộ này (ví dụ "Từ vựng A1"). Rỗng nếu không thuộc nhóm nào.
  final String groupName;
  final DateTime createdAt;

  /// Số từ trong bộ (chỉ để hiển thị, không lưu thành cột).
  final int wordCount;

  /// Tên đầy đủ để phân biệt các chủ đề cùng tên ở nhóm khác: "Từ vựng A1 › Gia đình".
  String get fullName => groupName.isEmpty ? name : '$groupName › $name';

  Deck copyWith({
    int? id,
    String? name,
    String? description,
    int? colorIndex,
    String? language,
    String? groupName,
    DateTime? createdAt,
    int? wordCount,
  }) {
    return Deck(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      colorIndex: colorIndex ?? this.colorIndex,
      language: language ?? this.language,
      groupName: groupName ?? this.groupName,
      createdAt: createdAt ?? this.createdAt,
      wordCount: wordCount ?? this.wordCount,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'description': description,
        'color': colorIndex,
        'language': language,
        'group_name': groupName,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory Deck.fromMap(Map<String, Object?> map) => Deck(
        id: map['id'] as int?,
        name: map['name'] as String,
        description: (map['description'] as String?) ?? '',
        colorIndex: (map['color'] as int?) ?? 0,
        language: (map['language'] as String?) ?? 'en-US',
        groupName: (map['group_name'] as String?) ?? '',
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
        wordCount: (map['word_count'] as int?) ?? 0,
      );
}
