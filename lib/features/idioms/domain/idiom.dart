import 'package:equatable/equatable.dart';

class Idiom extends Equatable {
  const Idiom({
    required this.id,
    required this.rajasthaniText,
    required this.hindiMeaning,
    required this.englishMeaning,
    required this.categoryId,
    this.romanTransliteration,
    this.usageContext,
    this.tone,
    this.chatExample,
    this.sortOrder = 0,
  });

  final String id;
  final String rajasthaniText;
  final String hindiMeaning;
  final String englishMeaning;
  final String categoryId;
  final String? romanTransliteration;
  final String? usageContext;
  final String? tone;
  final String? chatExample;
  final int sortOrder;

  String get shareText {
    final contextLines = [
      if (tone != null) 'Tone: $tone',
      if (usageContext != null) 'When to use: $usageContext',
      if (chatExample != null) 'Chat example: $chatExample',
    ];

    return [
      rajasthaniText,
      ?romanTransliteration,
      '',
      hindiMeaning,
      englishMeaning,
      if (contextLines.isNotEmpty) '',
      ...contextLines,
    ].join('\n');
  }

  factory Idiom.fromFirestore(String id, Map<String, dynamic> data) {
    return Idiom(
      id: id,
      rajasthaniText: _requiredString(data, 'rajasthaniText'),
      hindiMeaning: _requiredString(data, 'hindiMeaning'),
      englishMeaning: _requiredString(data, 'englishMeaning'),
      categoryId: _requiredString(data, 'categoryId'),
      romanTransliteration: _optionalString(data, 'romanTransliteration'),
      usageContext: _optionalString(data, 'usageContext'),
      tone: _optionalString(data, 'tone'),
      chatExample: _optionalString(data, 'chatExample'),
      sortOrder: (data['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  static String _requiredString(Map<String, dynamic> data, String field) {
    final value = data[field];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('Idiom document is missing "$field".');
    }
    return value.trim();
  }

  static String? _optionalString(Map<String, dynamic> data, String field) {
    final value = data[field];
    if (value == null) return null;
    if (value is! String) {
      throw FormatException('Idiom document has an invalid "$field".');
    }

    final trimmedValue = value.trim();
    return trimmedValue.isEmpty ? null : trimmedValue;
  }

  @override
  List<Object?> get props => [
    id,
    rajasthaniText,
    hindiMeaning,
    englishMeaning,
    categoryId,
    romanTransliteration,
    usageContext,
    tone,
    chatExample,
    sortOrder,
  ];
}
