import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../design_system/design_system.dart';

/// El aviso de que la cuenta y los datos viven solo en este teléfono (sin nube)
/// y de que, si se olvida la contraseña, solo sirve el código de recuperación.
/// Va arriba de los campos de crear la cuenta.
class AvisoModoLocal extends StatelessWidget {
  const AvisoModoLocal({super.key});

  @override
  Widget build(BuildContext context) {
    final LiqTokens tokens = context.liq;
    final String texto = context.l10n.sesionAvisoModoLocal;

    return LiqCard(
      key: const ValueKey<String>('aviso-modo-local'),
      color: tokens.colors.accentTint,
      child: Semantics(
        container: true,
        label: texto,
        excludeSemantics: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(Icons.info_outline, size: 20, color: tokens.colors.accent),
            SizedBox(width: tokens.space.s12),
            Expanded(child: Text(texto, style: tokens.text.body)),
          ],
        ),
      ),
    );
  }
}
