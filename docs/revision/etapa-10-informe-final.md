# Etapa 10 · Revisión final de calidad (informe final)

Fecha: 26 de noviembre de 2026. Cierra las etapas 7 a 10 del plan. Antes de
leerlo: **lo que sigue sin verse en un juego real** está al final, en "Lo que falta
verificar".

## Estado en una mirada

| Medida | Resultado |
|---|---|
| Pruebas | **639** en verde, 0 en rojo (+ 8 del barrido visual, que se corren aparte) |
| Prueba de integración en el emulador | Pasa (juego completo con robo, con el hash real) |
| `flutter analyze` | Sin avisos |
| Cobertura de líneas | **92.3 %** (lógica del deporte 98 a 100 %) |
| Release arm64 | **23.2 MB** (con `--split-debug-info --obfuscate`; 24.7 MB sin) |
| Código | 19 563 líneas en `lib/` (134 archivos), 14 069 en `test/` (45 archivos de pruebas) |
| Decisiones documentadas | 11 (`docs/decisiones/`) y 4 informes de etapa (`docs/revision/`) |
| Commits | 17 |

## Contra la definición de "terminado" (documento maestro, sección 11)

| # | Criterio | Estado | Evidencia |
|---|---|---|---|
| 1 | Coincide con el diseño, solo con tokens y componentes | **Parcial.** Todo usa tokens y componentes `Liq*` y se revisó la coherencia entre las 31 pantallas, pero los mockups originales **no están en el repositorio**: no se comparó pixel a pixel | Etapa 7 |
| 2 | Todos los estados resueltos | **Sí** para listas (vacío y con datos), Inicio, Estadísticas, pantallas de sistema (cargando y error) | Etapa 7 |
| 3 | Datos reales de la base local | **Sí** | Todas las pruebas usan la base y los repositorios reales |
| 4 | Accesibilidad y texto grande | **Sí.** 0 fallas de área táctil y de etiquetas en 31 pantallas × 5 configuraciones; contraste medido ≥ 5.0:1; se corrigieron 4 defectos con texto al 200 % | Etapa 7 |
| 5 | Al menos tres tamaños | **Sí:** cinco configuraciones (incluido el A55: 384 × 832) | Etapa 7 |
| 6 | Pruebas proporcionales al riesgo | **Sí:** la lógica del deporte y la seguridad con cobertura casi completa | Etapa 8 |
| 7 | `analyze` y `test` | **Sí** | Arriba |
| 8 | Revisión visual real con evidencia | **Parcial.** Capturas de pruebas de widgets con las fuentes reales, capturas del emulador y capturas tuyas del A55 (botón de robo). Falta una pasada completa en el teléfono | Etapas 7 y 8 |
| 9 | Sin jank en modo profile | **Parcial.** Medido en el emulador (captura: 3 % de cuadros lentos de armado; Estadísticas: 4.6 % de cuadros lentos de dibujo). **No medido en el A55** | Etapa 9 |

## Funcionalidades

**Confirmadas e implementadas** (probadas; las marcadas † también vistas en el
emulador o en tu teléfono):

- Equipo y jugadores: alta, edición, perfil con estadísticas †
- Juegos: lista, programar, asistencia, orden al bat (arrastrar), editar, cancelar, iniciar †
- Captura en vivo: 11 resultados de turno, **robos de base**, corredores, outs, deshacer, corrección manual de corredores, carreras del rival por entrada, terminar †
- **Reglas de tu liga**: 7 entradas, 10 bateadores, sin bateador designado, misericordia (aviso)
- Estadísticas: AVG, OBP, SLG, OPS, tendencia semanal, filtros (Temporada, Últimos 5, Amistosos, modalidad) †
- Box score y exportación como imagen y PDF †
- **Cuenta local con seguridad real:** contraseña con hash lento, código de recuperación, bloqueo progresivo y automático, vista previa tapada †
- **Base de datos cifrada** y **entrada con el PIN del teléfono** †
- Sin conexión: todo funciona sin internet y no pide el permiso de internet

**Propuestas pendientes de tu aprobación:**

- SB y CS como columnas del box score y en estadísticas de equipo y temporada (hoy solo perfil y nota al pie)
- Wild pitch, passed ball, balk y pickoff como jugadas propias
- Comparador de jugadores y sugeridor de alineación (la pestaña Lineup es una pantalla reservada)
- ~~Respaldo y exportación de todos los datos~~ *(hecho: `0012`)*
- Cuentas en la nube (implica costos y privacidad: necesita aprobación expresa)

**Reglas que siguen como propuesta mía:** un robo mueve una sola base; el out al
robar no se distingue de un pickoff; el aviso de misericordia no termina el juego
solo.

## Riesgos y cosas que conviene saber

1. **El respaldo es manual** *(actualizado después de este informe: ya existe,
   ver `0012-respaldo-y-exportacion`)*. Desde Ajustes › Respaldo y hojas de cálculo
   se genera un archivo cifrado con todo; sin él, si desinstalas la app o pierdes
   el teléfono, se pierden cuenta, equipo, jugadores y juegos. **No hay respaldo
   automático ni recordatorio**: hay que acordarse de hacerlo.
2. **Sin contraseña ni código no hay recuperación**, por diseño (sin nube nadie
   puede restablecerla). Anotar el código en papel es obligatorio.
3. **La contraseña ofrece protección real contra copias del archivo**, pero una
   contraseña corta se puede adivinar sin conexión (no rigen las esperas): conviene
   una larga.
4. **iOS no se ha ejecutado.** El código de Keychain y Face ID está escrito pero sin
   probar (sin Mac).
5. **Medidas de rendimiento solo en emulador.** Falta jank y batería en el A55.

## Antes de publicar en una tienda

- Un identificador de aplicación propio (hoy `com.example.lineupiq`, de plantilla).
- Firma de producción (hoy el release se firma con la llave de depuración).
- Nombre visible con mayúsculas ("LineupIQ"), ícono y pantalla de inicio propios.
- Licencias de las fuentes en la pantalla de licencias.
- Política de privacidad (la app no envía nada fuera del teléfono, salvo lo que tú
  compartas).
- Compilar con `--split-debug-info --obfuscate` y guardar `build/simbolos`.

## Lo que falta verificar (necesita tu teléfono)

1. **La guía de prueba manual** (`etapa-8-pruebas.md`, parte 2), sobre todo la
   captura **en un partido real**.
2. **Robos, misericordia y el orden de 10** en un juego de verdad (hasta ahora
   solo hay pruebas automáticas y el botón visto en tu pantalla).
3. **Rendimiento en el A55** (instalar la prueba reemplaza tu app: hacerlo después
   de tus pruebas).

## Documentación entregada

| Qué | Dónde |
|---|---|
| Diagramas actualizados (arquitectura, clases, base de datos, estados y flujos) | `docs/diagramas/` |
| Qué cambió frente al UML y el esquema entregados | `docs/diagramas/cambios-respecto-al-diseno-entregado.md` |
| Decisiones de diseño (0001 a 0011) | `docs/decisiones/` |
| Informes de las etapas 7 a 10 | `docs/revision/` |
| Material para el reporte técnico | `docs/reporte-tecnico/material-para-el-reporte.md` |

## Skills

No se cargaron Skills en las etapas 7 a 10. Se aplicaron las guías de accesibilidad
y de análisis de tamaño de Flutter y el criterio propio; se anotó en cada informe.

## Cierre

Las diez etapas del plan están completas. **El producto está listo para probarse
en un juego real**; lo que queda es validación con uso, no construcción. Los
siguientes pasos que recomiendo, en este orden: (1) la prueba en un partido real y
tus observaciones, (2) respaldo y exportación de los datos, (3) lo que salga de
la prueba (por ejemplo wild pitch o SB y CS en el box score), (4) la preparación
para publicar.
