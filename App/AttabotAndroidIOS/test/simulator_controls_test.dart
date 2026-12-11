import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proyecto_tec/features/simulator/components/grid_simulator.dart';
import 'package:proyecto_tec/shared/styles/colors.dart';

Finder get _gridPainterFinder => find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint && widget.painter is GridBackgroundPainter,
    );

Offset _gridOffset(WidgetTester tester) {
  final customPaint = tester.widget<CustomPaint>(_gridPainterFinder);
  return (customPaint.painter! as GridBackgroundPainter).offset;
}

Widget _buildSimulation({
  required bool paused,
  required int stopSignal,
  List<String> instructions = const ['Avanzar 180 cm'],
  ValueChanged<String>? onInstructionChange,
  ValueChanged<CompletedSimulatorRoute>? onRouteCompleted,
  int restartSignal = 0,
}) {
  return MaterialApp(
    home: Center(
      child: SizedBox(
        width: 180,
        height: 180,
        child: SimulationArea(
          instructions: instructions,
          paused: paused,
          stopSignal: stopSignal,
          restartSignal: restartSignal,
          onInstructionChange: onInstructionChange,
          onRouteCompleted: onRouteCompleted,
        ),
      ),
    ),
  );
}

Future<void> _startLongMovement(WidgetTester tester) async {
  for (int i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pump(const Duration(milliseconds: 200));
}

Future<void> _checkPng(
  Uint8List png,
  void Function(Size size, int Function(int x, int y) pixel) check,
) async {
  final codec = await ui.instantiateImageCodec(png);
  try {
    final image = (await codec.getNextFrame()).image;
    try {
      final pixels = (await image.toByteData())!;
      int pixel(int x, int y) {
        final offset = (y * image.width + x) * 4;
        return (pixels.getUint8(offset + 3) << 24) |
            (pixels.getUint8(offset) << 16) |
            (pixels.getUint8(offset + 1) << 8) |
            pixels.getUint8(offset + 2);
      }

      check(Size(image.width.toDouble(), image.height.toDouble()), pixel);
    } finally {
      image.dispose();
    }
  } finally {
    codec.dispose();
  }
}

void main() {
  Future<void> elapse(WidgetTester tester, int milliseconds) async {
    for (var elapsed = 0; elapsed < milliseconds; elapsed += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets(
      'PNG covers the full route and can include the matching tiled background',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    CompletedSimulatorRoute? route;
    await tester.pumpWidget(
      _buildSimulation(
        paused: false,
        stopSignal: 0,
        instructions: const [
          'Avanzar 216 cm',
          'Girar a la derecha 90°',
          'Lápiz activado',
          'Avanzar 144 cm',
        ],
        onRouteCompleted: (completed) => route = completed,
      ),
    );
    await elapse(tester, 9500);
    expect(route, isNull);
    await elapse(tester, 2500);
    expect(route, isNotNull);

    await tester.runAsync(() async {
      final png = await route!.toPng();
      await _checkPng(png, (size, pixel) {
        // The 180 × 180 viewport cannot fit either leg at the original scale.
        expect(size.width, closeTo(360, 1));
        expect(size.height, closeTo(504, 1));
        expect(pixel(36, size.height.round() - 36), primaryBlue.toARGB32());
        expect(pixel(size.width ~/ 2, 36), secondaryPurple.toARGB32());
        expect(pixel(size.width.round() - 36, 36), secondaryPurple.toARGB32());
        expect(pixel(8, 8), Colors.white.toARGB32());
      });

      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder)
        ..drawColor(Colors.blue, ui.BlendMode.src)
        ..drawRect(
            const Rect.fromLTWH(0, 0, 2, 2), ui.Paint()..color = Colors.red);
      final picture = recorder.endRecording();
      try {
        final tile = await picture.toImage(4, 4);
        try {
          final pngWithBackground = await route!.toPng(
            background: (image: tile, viewportSize: const Size(72, 90)),
          );
          await _checkPng(pngWithBackground, (size, pixel) {
            // The colored quadrant repeats every 72 px on both axes. Its
            // placement is anchored to the robot's starting position.
            final tintedRed = Color.alphaBlend(
                Colors.red.withValues(alpha: 0.3), Colors.white);
            final tintedBlue = Color.alphaBlend(
                Colors.blue.withValues(alpha: 0.3), Colors.white);
            expect(pixel(12, 12), tintedRed.toARGB32());
            expect(pixel(48, 12), tintedBlue.toARGB32());
            expect(pixel(12, 48), tintedBlue.toARGB32());
            expect(pixel(84, 84), tintedRed.toARGB32());
            expect(pixel(300, 444), tintedRed.toARGB32());
            expect(pixel(size.width ~/ 2, 36), secondaryPurple.toARGB32());
          });
        } finally {
          tile.dispose();
        }
      } finally {
        picture.dispose();
      }
    });
  });

  testWidgets('wait lasts 5 active seconds and pause preserves remaining time',
      (tester) async {
    var current = '';
    Widget simulation(bool paused) => _buildSimulation(
          paused: paused,
          stopSignal: 0,
          instructions: const ['Esperar 5 segundos', 'Avanzar 18 cm'],
          onInstructionChange: (instruction) => current = instruction,
        );
    await tester.pumpWidget(simulation(false));
    await elapse(tester, 2000);
    expect(current, 'Esperar 5 segundos');
    expect(_gridOffset(tester), Offset.zero);

    await tester.pumpWidget(simulation(true));
    await elapse(tester, 7000);
    expect(current, 'Esperar 5 segundos');
    expect(_gridOffset(tester), Offset.zero);

    await tester.pumpWidget(simulation(false));
    await elapse(tester, 2900);
    expect(current, 'Esperar 5 segundos');
    await elapse(tester, 100);
    expect(current, 'Avanzar 18 cm');
    expect(_gridOffset(tester), Offset.zero);
    await elapse(tester, 1000);
    expect(_gridOffset(tester), isNot(Offset.zero));

    await tester.pumpWidget(const SizedBox.shrink());
    await elapse(tester, 100);
  });

  testWidgets('stop cancels a wait and restart begins a fresh 5 seconds',
      (tester) async {
    var current = '';
    Widget simulation(int stop, int restart) => _buildSimulation(
          paused: false,
          stopSignal: stop,
          restartSignal: restart,
          instructions: const ['Esperar 5 segundos', 'Avanzar 18 cm'],
          onInstructionChange: (instruction) => current = instruction,
        );
    await tester.pumpWidget(simulation(0, 0));
    await elapse(tester, 2000);
    await tester.pumpWidget(simulation(1, 0));
    await elapse(tester, 6000);
    expect(current, isEmpty);
    expect(_gridOffset(tester), Offset.zero);

    await tester.pumpWidget(simulation(1, 1));
    await elapse(tester, 4900);
    expect(current, 'Esperar 5 segundos');
    await elapse(tester, 100);
    expect(current, 'Avanzar 18 cm');

    await tester.pumpWidget(const SizedBox.shrink());
    await elapse(tester, 100);
  });

  testWidgets('pause freezes and resume continues an active movement',
      (tester) async {
    await tester.pumpWidget(_buildSimulation(paused: false, stopSignal: 0));
    await _startLongMovement(tester);

    final offsetBeforePause = _gridOffset(tester);
    expect(offsetBeforePause, isNot(Offset.zero));

    await tester.pumpWidget(_buildSimulation(paused: true, stopSignal: 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(_gridOffset(tester), offsetBeforePause);

    await tester.pumpWidget(_buildSimulation(paused: false, stopSignal: 0));
    await tester.pump(const Duration(milliseconds: 200));
    expect(_gridOffset(tester), isNot(offsetBeforePause));

    await tester.pumpWidget(_buildSimulation(paused: false, stopSignal: 1));
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('stop freezes an active movement at its current position',
      (tester) async {
    await tester.pumpWidget(_buildSimulation(paused: false, stopSignal: 0));
    await _startLongMovement(tester);

    await tester.pumpWidget(_buildSimulation(paused: false, stopSignal: 1));
    await tester.pump(const Duration(milliseconds: 50));
    final offsetAfterStop = _gridOffset(tester);

    await tester.pump(const Duration(milliseconds: 500));
    expect(_gridOffset(tester), offsetAfterStop);
  });
}
