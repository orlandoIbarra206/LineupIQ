# 0001 · Sistema de diseño (etapa 4)

Estado: **pendiente de aprobación del usuario** (puerta de la etapa 4).

## Qué se construyó

- `lib/design_system/tokens/`: colores, espaciado, radios, movimiento y estilos
  de texto. Un solo `ThemeExtension` (`LiqTokens`) con un solo acceso:
  `context.liq`.
- `lib/design_system/theme/`: `buildLiqTheme()`. Material 3 oscuro, `ColorScheme`
  armado a mano (sin `fromSeed`), sin tinte de superficie ni efectos de tinta.
- `lib/design_system/components/`: `LiqPressable`, `LiqButton`, `LiqCard`,
  `LiqMetricCard`, `LiqStatusPill`, `LiqSegmentedControl`, `LiqPlayerRow`,
  `LiqNavBar`, `LiqResultGrid`, `LiqOutsIndicator`, `LiqDiamond`,
  `LiqLineChart`.
- `lib/design_system/gallery/`: catálogo, solo en modo debug. Todas sus cifras
  y nombres son ejemplos rotulados como tales.
- Fuentes Fraunces y Manrope como assets (licencia OFL, copia en
  `assets/fonts/`). Origen: repositorio `google/fonts`.

Sin dependencias nuevas en `pubspec.yaml`. Se quitó `cupertino_icons`, que no se
usa.

## Valores tomados de los mockups, no de la tabla de tokens (por confirmar)

| Elemento | Valor |
|---|---|
| `bodyStrong` | Manrope 15 / 600 |
| `bodySmall` | Manrope 13 / 400, atenuado |
| `pill` | Manrope 12 / 700 |
| `navLabel` | Manrope 10 / 600 |
| `figureL` / `figureM` / `figureS` | Fraunces 28 / 22 / 17, peso 500 |
| Botón de resultado | 56 dp de alto |
| Opacidad de deshabilitado | 0.4 |
| Duración de dibujo de gráfica | 450 ms |
| Nombres de espaciado | `s4` … `s40` (el documento lista 8 valores para 10 nombres) |

## Hallazgos

1. **Contraste.** El texto de los pills verde y rojo no llega a AA (4.5:1):
   verde 4.41, rojo 3.55 (12 px sobre el color al 15 % encima de `surface`).
   El resto de los pares medidos pasa. No se tocaron los tonos (regla 1:1). La
   prueba que lo verifica está omitida a propósito en
   `test/design_system/contrast_test.dart`.
2. **Cifras tabulares.** Manrope las tiene; Fraunces no. Las cifras en serif se
   alinean a la derecha, pero no son tabulares. Para tablas de varias columnas
   conviene usar Manrope.
3. **Íconos.** Se usan los de contorno incluidos en Flutter
   (`Icons.*_outlined`). Los específicos de béisbol (diamante) son propios.
4. **Localización.** Aún no hay `flutter_localizations` ni `intl`; se agregan
   en la etapa 5/6.
5. **Licencias de fuentes.** Falta registrarlas en la pantalla de licencias de
   la app (etapa 10).
