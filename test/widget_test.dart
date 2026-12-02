import 'package:flutter_test/flutter_test.dart';
import 'package:abasto_zona/main.dart';

void main() {
  testWidgets('La pantalla de inicio muestra el titulo', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('AbastoZona'), findsOneWidget);
  });
}
