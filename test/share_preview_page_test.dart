import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rajasthani_ras/features/idioms/domain/idiom.dart';
import 'package:rajasthani_ras/features/themes/domain/idiom_theme.dart';
import 'package:rajasthani_ras/features/themes/domain/theme_repository.dart';
import 'package:rajasthani_ras/features/themes/presentation/pages/share_preview_page.dart';

void main() {
  const idiom = Idiom(
    id: 'daily-chat-1',
    rajasthaniText: 'Saying',
    hindiMeaning: 'Meaning',
    englishMeaning: 'Translation',
    categoryId: 'daily_chat',
  );

  testWidgets('shows only themes matching the idiom category', (tester) async {
    _useTallViewport(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: SharePreviewPage(
          idiom: idiom,
          themeRepository: _FakeThemeRepository([
            _theme('daily', 'Daily Chat'),
            _theme('hyphenated', 'daily-chat'),
            _theme('funny', 'Funny'),
          ]),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Daily Chat'), findsOneWidget);
    expect(find.text('daily-chat'), findsOneWidget);
    expect(find.text('Funny'), findsNothing);
    expect(
      find.textContaining('No category-specific backgrounds'),
      findsNothing,
    );
  });

  testWidgets('falls back to all themes when the category has no match', (
    tester,
  ) async {
    _useTallViewport(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: SharePreviewPage(
          idiom: idiom,
          themeRepository: _FakeThemeRepository([
            _theme('funny', 'Funny'),
            _theme('swag', 'Swag'),
          ]),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Funny'), findsOneWidget);
    expect(find.text('Swag'), findsOneWidget);
    expect(
      find.textContaining('No category-specific backgrounds'),
      findsOneWidget,
    );
  });

  testWidgets('artwork places the brand below the logo without translations', (
    tester,
  ) async {
    _useTallViewport(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: SharePreviewPage(
          idiom: idiom,
          themeRepository: _FakeThemeRepository([
            _theme('daily', 'Daily Chat'),
          ]),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Saying'), findsOneWidget);
    final logo = find.image(
      const AssetImage('assets/images/rajasthani_ras_logo.png'),
    );
    final brand = find.text('RAJASTHANI RAS');
    expect(logo, findsOneWidget);
    expect(brand, findsOneWidget);
    expect(
      tester.getTopLeft(brand).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(logo).dy),
    );
    expect(find.text('Meaning'), findsNothing);
    expect(find.text('Translation'), findsNothing);
    expect(find.byType(ClipOval), findsOneWidget);
  });
}

void _useTallViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

IdiomTheme _theme(String id, String name) =>
    IdiomTheme(id: id, name: name, imageUrl: 'https://example.com/$id.jpg');

class _FakeThemeRepository implements ThemeRepository {
  const _FakeThemeRepository(this.themes);

  final List<IdiomTheme> themes;

  @override
  Future<List<IdiomTheme>> getActiveThemes() async => themes;
}
