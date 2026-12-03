import 'package:flutter_test/flutter_test.dart';
import 'package:rajasthani_ras/features/idioms/domain/idiom.dart';

void main() {
  const legacyDocument = {
    'rajasthaniText': 'Sample saying',
    'hindiMeaning': 'Hindi meaning',
    'englishMeaning': 'English meaning',
    'categoryId': 'funny',
  };

  test('older Firestore documents work without optional context fields', () {
    final idiom = Idiom.fromFirestore('sample', legacyDocument);

    expect(idiom.usageContext, isNull);
    expect(idiom.tone, isNull);
    expect(idiom.chatExample, isNull);
  });

  test('trims context fields and includes them in share text', () {
    final idiom = Idiom.fromFirestore('sample', {
      ...legacyDocument,
      'romanTransliteration': '  sample saying  ',
      'usageContext': '  When the amount is far too small.  ',
      'tone': '  Playful  ',
      'chatExample': '  Only one for the whole group?  ',
    });

    expect(idiom.usageContext, 'When the amount is far too small.');
    expect(idiom.tone, 'Playful');
    expect(idiom.chatExample, 'Only one for the whole group?');
    expect(
      idiom.shareText,
      'Sample saying\n'
      'sample saying\n'
      '\n'
      'Hindi meaning\n'
      'English meaning\n'
      '\n'
      'Tone: Playful\n'
      'When to use: When the amount is far too small.\n'
      'Chat example: Only one for the whole group?',
    );
  });

  test('rejects non-string context fields', () {
    expect(
      () =>
          Idiom.fromFirestore('sample', {...legacyDocument, 'chatExample': 42}),
      throwsFormatException,
    );
  });
}
