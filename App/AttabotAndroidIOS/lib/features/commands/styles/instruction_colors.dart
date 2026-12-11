import 'package:flutter/material.dart';
import 'package:proyecto_tec/features/commands/enums/command_types.dart';

typedef InstructionColors = ({Color background, Color deleteIcon});

/// The instruction card palette is separate from the command buttons and trail.
InstructionColors instructionColorsFor(CommandType type) => switch (type) {
      CommandType.moveForward || CommandType.moveBackward => (
          background: const Color(0xFF55A2DA),
          deleteIcon: const Color(0xFF2683B9),
        ),
      CommandType.rotateLeft || CommandType.rotateRight => (
          background: const Color(0xFFF5AA81),
          deleteIcon: const Color(0xFFBF8371),
        ),
      CommandType.activateObjectDetection ||
      CommandType.deactivateObjectDetection =>
        (
          background: const Color(0xFFF0C95E),
          deleteIcon: const Color(0xFFB89B4F),
        ),
      CommandType.initCycle || CommandType.endCycle => (
          background: const Color(0xFF8ED9A4),
          deleteIcon: const Color(0xFF56AA8B),
        ),
      CommandType.activateTool || CommandType.deactivateTool => (
          background: const Color(0xFFB699F4),
          deleteIcon: const Color(0xFF9184C9),
        ),
      CommandType.wait => (
          background: const Color(0xFFF6A8CE),
          deleteIcon: const Color(0xFFB16899),
        ),
      CommandType.commandHeader || CommandType.commandFooter => (
          background: Colors.white,
          deleteIcon: const Color(0xFFBDBDBD),
        ),
    };
