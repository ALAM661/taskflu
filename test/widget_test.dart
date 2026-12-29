import 'package:flutter_test/flutter_test.dart';
import 'package:carrez_connect/main.dart';

void main() {
  testWidgets('Carrez Connect login screen', (tester) async {
    await tester.pumpWidget(const CarrezConnectApp());

    expect(find.text('Carrez Connect'), findsOneWidget);
    expect(find.text('Bienvenue'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
    expect(find.text('Se connecter avec mon visage'), findsOneWidget);
  });
}
