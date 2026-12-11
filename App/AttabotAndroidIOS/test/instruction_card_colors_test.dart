import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:proyecto_tec/features/commands/components/instruction_tile.dart';
import 'package:proyecto_tec/features/commands/enums/command_types.dart';
import 'package:proyecto_tec/features/commands/models/command.dart';
import 'package:proyecto_tec/features/commands/services/command_service.dart';
import 'package:proyecto_tec/pages/history_page.dart';

void main() {
  for (final simplified in [false, true]) {
    testWidgets('historial en modo ${simplified ? 'simplificado' : 'manual'}',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 1050);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final cases = [
        (Command(CommandType.moveForward, 18), 0xFF55A2DA, 0xFF2683B9),
        (Command(CommandType.rotateRight, 90), 0xFFF5AA81, 0xFFBF8371),
        (
          Command(CommandType.activateObjectDetection, null),
          0xFFF0C95E,
          0xFFB89B4F,
        ),
        (Command(CommandType.initCycle, 1), 0xFF8ED9A4, 0xFF56AA8B),
        (Command(CommandType.activateTool, null), 0xFFB699F4, 0xFF9184C9),
        (Command(CommandType.wait, null), 0xFFF6A8CE, 0xFFB16899),
        (Command(CommandType.endCycle, null), 0xFF8ED9A4, null),
      ];
      final service = CommandService()
        ..setSimplifiedMode(simplified)
        ..replaceCommands(cases.map((item) => item.$1).toList());
      addTearDown(service.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: service,
          child: const MaterialApp(
              home: Scaffold(body: HistoryPage(embedded: true))),
        ),
      );
      await tester.pumpAndSettle();

      for (final (index, (command, background, deleteIcon)) in cases.indexed) {
        final tile = find.byKey(ValueKey('instruction_$index'));
        expect(tester.widget<InstructionTile>(tile).command, same(command));
        final surface = tester.widget<Material>(
          find.descendant(of: tile, matching: find.byType(Material)).first,
        );
        expect(surface.color, Color(background));
        final delete =
            find.descendant(of: tile, matching: find.byIcon(Icons.delete));
        if (deleteIcon == null) {
          expect(delete, findsNothing);
        } else {
          expect(tester.widget<Icon>(delete).color, Color(deleteIcon));
        }
      }
      expect(tester.takeException(), isNull);
    });
  }
}
