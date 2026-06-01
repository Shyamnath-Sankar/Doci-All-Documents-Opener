import 'package:flutter_test/flutter_test.dart';
import 'package:all_doc_viewer/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const AllDocViewerApp());
    expect(find.byType(AllDocViewerApp), findsOneWidget);
  });
}
