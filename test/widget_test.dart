import 'package:flutter_test/flutter_test.dart';

import 'package:poster_maker_tamil_editor/main.dart';

void main() {
  testWidgets('App launches editor with toolbar labels', (WidgetTester tester) async {
    await tester.pumpWidget(const PosterMakerApp());

    expect(find.text('Poster Maker'), findsOneWidget);
    expect(find.text('Text'), findsOneWidget);
    expect(find.text('Sticker'), findsOneWidget);
    expect(find.text('Text Art'), findsOneWidget);
    expect(find.text('Picture'), findsOneWidget);
    expect(find.text('Background'), findsOneWidget);
  });
}
