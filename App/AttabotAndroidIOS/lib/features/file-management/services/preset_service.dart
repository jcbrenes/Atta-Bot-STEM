import 'dart:convert';

import 'package:flutter/services.dart';

class InstructionPreset {
  final String name;
  final String assetPath;
  final PresetIcon icon;

  const InstructionPreset({
    required this.name,
    required this.assetPath,
    this.icon = PresetIcon.square,
  });
}

enum PresetIcon {
  square,
  triangle,
  koch,
  frequencyHorizontal,
  frequencyVertical,
}

class PresetService {
  static const List<InstructionPreset> availablePresets = [
    InstructionPreset(
      name: 'Cuadrado',
      assetPath: 'assets/presets/cuadrado.dat',
      icon: PresetIcon.square,
    ),
    InstructionPreset(
      name: 'Cuadrado con ciclo',
      assetPath: 'assets/presets/cuadrado_con_ciclo.dat',
      icon: PresetIcon.square,
    ),
    InstructionPreset(
      name: 'Triángulo rectángulo',
      assetPath: 'assets/presets/triangulo_rectangulo.dat',
      icon: PresetIcon.triangle,
    ),
    InstructionPreset(
      name: 'Copo de Koch nivel 3',
      assetPath: 'assets/presets/copo_koch_nivel_3.dat',
      icon: PresetIcon.koch,
    ),
    InstructionPreset(
      name: 'Frecuencia horizontal',
      assetPath: 'assets/presets/frecuencia_horizontal.dat',
      icon: PresetIcon.frequencyHorizontal,
    ),
    InstructionPreset(
      name: 'Frecuencia horizontal con ciclo',
      assetPath: 'assets/presets/frecuencia_horizontal_con_ciclo.dat',
      icon: PresetIcon.frequencyHorizontal,
    ),
    InstructionPreset(
      name: 'Frecuencia vertical',
      assetPath: 'assets/presets/frecuencia_vertical.dat',
      icon: PresetIcon.frequencyVertical,
    ),
    InstructionPreset(
      name: 'Frecuencia vertical con ciclo',
      assetPath: 'assets/presets/frecuencia_vertical_con_ciclo.dat',
      icon: PresetIcon.frequencyVertical,
    ),
  ];

  Future<List<String>> loadPreset(InstructionPreset preset) async {
    final source = await rootBundle.loadString(preset.assetPath);
    final decoded = jsonDecode(source);

    if (decoded is! List || decoded.any((item) => item is! String)) {
      throw const FormatException(
          'El preset no contiene instrucciones válidas');
    }

    return List<String>.from(decoded);
  }
}
