import 'package:flutter/material.dart';
import 'package:proyecto_tec/shared/components/ui/images/atta_face.dart';
import 'package:proyecto_tec/shared/styles/colors.dart';

/// Shared success notice for saving instructions and applying parameters.
Future<void> showAttaSuccessDialog(
  BuildContext context, {
  required String message,
  bool useRootNavigator = true,
}) async {
  await showDialog<void>(
    context: context,
    useRootNavigator: useRootNavigator,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: neutralDarkBlueAD,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: neutralWhite, width: 4),
      ),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AttaFace(size: 96, variant: AttaFaceVariant.happy),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: neutralWhite,
              fontFamily: 'Poppins',
              fontSize: 16,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text(
            'Continuar',
            style: TextStyle(color: neutralWhite, fontFamily: 'Poppins'),
          ),
        ),
      ],
    ),
  );
}
