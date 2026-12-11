import 'dart:typed_data';

import 'package:flutter/material.dart';

Future<bool> showSimulatorExportPreview(
    BuildContext context, Uint8List png) async {
  return await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Vista previa del recorrido'),
          scrollable: true,
          content: SizedBox(
            width: 460,
            height: MediaQuery.sizeOf(dialogContext).height * 0.5,
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Image.memory(
                png,
                fit: BoxFit.contain,
                semanticLabel: 'PNG del recorrido completo',
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              icon: const Icon(Icons.download),
              label: const Text('Guardar PNG'),
            ),
          ],
        ),
      ) ??
      false;
}
