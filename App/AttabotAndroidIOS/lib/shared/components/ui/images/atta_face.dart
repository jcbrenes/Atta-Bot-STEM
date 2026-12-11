import 'package:flutter/material.dart';
import 'package:proyecto_tec/shared/components/ui/images/bot_asset_image.dart';

enum AttaFaceVariant {
  happy('assets/face_1.svg'),
  sad('assets/face_2.svg'),
  surprised('assets/face_3.svg');

  const AttaFaceVariant(this.assetPath);

  final String assetPath;
}

class AttaFace extends StatelessWidget {
  const AttaFace({
    super.key,
    required this.size,
    this.variant = AttaFaceVariant.surprised,
  });

  final double size;
  final AttaFaceVariant variant;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: BotAssetImage(assetPath: variant.assetPath),
      );
}
