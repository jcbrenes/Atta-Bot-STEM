import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:proyecto_tec/features/bot-control/dialogs/default_movement_dialog.dart';
import 'package:proyecto_tec/features/commands/components/save_instructions_dialog.dart';
import 'package:proyecto_tec/features/commands/components/warning_mode_dialog.dart';
import 'package:proyecto_tec/features/commands/services/command_service.dart';
import 'package:proyecto_tec/pages/history_page.dart';
import 'package:proyecto_tec/shared/components/ui/images/atta_face.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final poppins = FontLoader('Poppins')
      ..addFont(rootBundle.load('fonts/Poppins-Regular.ttf'))
      ..addFont(rootBundle.load('fonts/Poppins-Bold.ttf'));
    await poppins.load();
  });

  test('Flutter carga los tres vectores originales de Figma', () async {
    for (final variant in AttaFaceVariant.values) {
      final vector = await vg.loadPicture(
        SvgAssetLoader(variant.assetPath),
        null,
      );
      addTearDown(vector.picture.dispose);
      expect(vector.size, const Size(498, 474), reason: variant.name);
    }
  });

  testWidgets('el historial vacío muestra la cara triste de Figma',
      (tester) async {
    final service = CommandService();
    addTearDown(service.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: service,
        child: const MaterialApp(
          home: Scaffold(body: HistoryPage(embedded: true)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final face = tester.widget<AttaFace>(find.byType(AttaFace));
    expect(face.variant, AttaFaceVariant.sad);
    expect(tester.getSize(find.byType(SvgPicture)), const Size.square(90));
  });

  testWidgets('los dos avisos usan el mismo SVG sin recortar', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                TextButton(
                  onPressed: () => WarningModeDialog.show(context),
                  child: const Text('Modo'),
                ),
                TextButton(
                  onPressed: () =>
                      SaveInstructionsDialog.showMenuForContext(context),
                  child: const Text('Guardar instrucciones'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    for (final label in ['Modo', 'Guardar instrucciones']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      final face = tester.widget<AttaFace>(find.byType(AttaFace));
      expect(face.variant, AttaFaceVariant.surprised);
      expect(tester.getSize(find.byType(SvgPicture)), const Size.square(96));
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
    }
  });

  for (final landscape in [false, true]) {
    testWidgets(
        'aplicar parámetros muestra la cara sonriente en ${landscape ? 'horizontal' : 'vertical'}',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize =
          landscape ? const Size(1000, 640) : const Size(420, 860);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final service = CommandService();
      addTearDown(service.dispose);
      final applied = <(int, int, int)>[];
      bool? result;
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: service,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    result = await showDialog<bool>(
                      context: context,
                      builder: (_) => DefaultMovementDialog(
                        initialDistance: 20,
                        initialAngle: 90,
                        initialCycle: 2,
                        onSetDefaults: (d, a, c) => applied.add((d, a, c)),
                      ),
                    );
                  },
                  child: const Text('Definir valores'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Definir valores'));
      await tester.pumpAndSettle();
      final applyButton = find.text('Aplicar parámetros');
      await tester.ensureVisible(applyButton);
      await tester.pumpAndSettle();
      await tester.tap(applyButton);
      await tester.pumpAndSettle();

      expect(applied, [(20, 90, 2)]);
      expect(result, isNull);
      expect(service.commandHistory, hasLength(2));
      expect(find.text('Se han aplicado los cambios en los parámetros.'),
          findsOneWidget);
      expect(tester.widget<AttaFace>(find.byType(AttaFace)).variant,
          AttaFaceVariant.happy);

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.byType(DefaultMovementDialog), findsNothing);
      expect(result, isTrue);
    });
  }
}
