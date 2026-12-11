import 'package:flutter/material.dart';
import 'package:proyecto_tec/features/commands/enums/command_types.dart';
import 'package:proyecto_tec/features/commands/models/command.dart';
import 'package:proyecto_tec/features/commands/styles/instruction_colors.dart';
import 'package:proyecto_tec/shared/styles/colors.dart';

class InstructionTile extends StatelessWidget {
  final Command command;
  final Widget? trailing;
  final VoidCallback? onTap;
  final double tilePadding;
  final int index;

  const InstructionTile({
    super.key,
    required this.command,
    this.trailing,
    this.onTap,
    required this.tilePadding,
    required this.index,
  });

  double get tileMargin => 8;

  TextStyle get titleTextStyle => const TextStyle(
        fontWeight: FontWeight.w700,
        color: neutralDarkBlue,
        fontFamily: "Poppins",
        fontSize: 13,
      );

  Widget _instructionIcon() {
    final asset = switch (command.action) {
      CommandType.activateObjectDetection ||
      CommandType.deactivateObjectDetection =>
        'obstacle_detection.png',
      CommandType.moveForward => 'forward_arrow.png',
      CommandType.moveBackward => 'backward_arrow.png',
      CommandType.rotateLeft || CommandType.rotateRight => 'rotate_right.png',
      CommandType.initCycle || CommandType.endCycle => 'cycle.png',
      CommandType.activateTool || CommandType.deactivateTool => 'pencil.png',
      _ => null,
    };
    return asset == null
        ? Icon(
            command.action == CommandType.wait
                ? Icons.timer_outlined
                : Icons.article_outlined,
            size: 20,
            color: neutralDarkBlue,
          )
        : Image.asset('assets/button_icons/$asset', width: 20, height: 20);
  }

  @override
  Widget build(BuildContext context) {
    final tileRadius = BorderRadius.circular(15);
    Widget mainContent = Row(
      children: [
        // Punto indicador
        Padding(
          padding: EdgeInsets.fromLTRB(10, 0, tilePadding, 0),
          child: const Icon(
            Icons.circle,
            color: neutralWhite,
            size: 6,
          ),
        ),

        // Caja completa de la instrucción
        Expanded(
          child: Container(
            margin: EdgeInsets.fromLTRB(0, tileMargin, 40, tileMargin),
            decoration: BoxDecoration(
              borderRadius: tileRadius,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  offset: const Offset(0, 2),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Material(
              color: instructionColorsFor(command.action).background,
              borderRadius: tileRadius,
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                onTap: onTap,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                title: Row(
                  children: [
                    _instructionIcon(),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        command.toUiString(),
                        style: titleTextStyle,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                    trailing ?? const SizedBox(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );

    return ReorderableDragStartListener(
      index: index,
      child: mainContent,
    );
  }
}
