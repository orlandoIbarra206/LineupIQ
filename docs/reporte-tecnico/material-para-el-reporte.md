# Material para el reporte técnico

No es el reporte: es **todo lo que hace falta para escribirlo**, ordenado como
podría ir el índice, con las cifras ya calculadas y de dónde sale cada cosa.

## 1. Resumen del producto (para la introducción)

LineupIQ es una aplicación móvil (Flutter) para el entrenador de béisbol y
softbol recreativo. Registra los turnos al bat **en vivo y sin conexión**,
calcula estadísticas (AVG, OBP, SLG, OPS) y las muestra por jugador, equipo,
temporada y modalidad (Fastpitch y Slowpitch), con tendencia semanal, y exporta el
box score como imagen o PDF. Todo vive en el teléfono y está protegido con
contraseña y cifrado: pensado para que **otro equipo no pueda ver las
estadísticas** aunque tome el teléfono.

**Problema que resuelve:** llevar el marcador y las estadísticas en papel es lento
y propenso a errores; las apps existentes son de pago, exigen internet o no
entienden las reglas de una liga amateur (10 bateadores, sin bateador designado,
misericordia, robos).

## 2. Objetivos y alcance

- **Dentro:** equipo y jugadores, juegos, captura en vivo con deshacer, robos,
  estadísticas y gráficas, box score y exportación, cuenta local segura, respaldo
  cifrado con restauración y exportación a hojas de cálculo (`decisiones/0012`).
- **Fuera (trabajo futuro):** nube, comparador de jugadores, sugeridor de
  alineación, respaldo automático, wild pitch / passed ball / balk, iOS
  verificado.
- Reglas de la liga **confirmadas por el usuario**; nunca se inventan datos
  deportivos.

## 3. Arquitectura (figuras en `docs/diagramas/`)

| Figura | Archivo |
|---|---|
| Capas y paquetes | `arquitectura.md` |
| Clases del dominio | `dominio.md` |
| Esquema relacional | `base-de-datos.md` |
| Estados, secuencias y flujos | `estados-y-flujos.md` |

**Decisiones de arquitectura para justificar:**

1. **MVVM por función** (`features/<nombre>/presentation` con un ViewModel por
   pantalla) y **dominio en Dart puro**, sin Flutter ni base de datos: la lógica
   del deporte se prueba sin interfaz.
2. **Event sourcing en la captura:** solo se guarda el evento de cada turno. La
   situación (outs, corredores, bateador), el marcador y las estadísticas **se
   derivan**. Deshacer es quitar el último evento y recalcular, así que **el
   estado nunca queda inconsistente**.
3. **Repositorios por agregado** con interfaz en el dominio e implementación en
   `data`: las pruebas usan bases en memoria; cambiar a cuentas en la nube solo
   cambiaría una implementación.
4. **Offline-first:** SQLite local (Drift). No hay permiso de internet.
5. **Sistema de diseño propio** (`Liq*`) con tokens: color, tipografía y espaciado
   en un solo lugar.

## 4. Pila tecnológica (versiones y licencias)

| Pieza | Versión | Para qué | Licencia |
|---|---|---|---|
| Flutter / Dart | 3.47 / 3.13 | Interfaz y lenguaje | BSD |
| Riverpod | 3.5 | Estado e inyección | MIT |
| go_router | 18.1 | Navegación y redirecciones por acceso | BSD |
| Drift | 2.35 | Base de datos tipada sobre SQLite | MIT |
| sqlite3 + SQLite3 Multiple Ciphers | 3.5 / 2.5 (SQLite 3.53) | Motor de base de datos **cifrado** | MIT / dominio público |
| crypto | 3.0 | HMAC-SHA-256 (base del hash de la contraseña) | BSD |
| flutter_secure_storage | 11.2 | Llave en Keystore/Keychain protegida por el PIN | BSD |
| pdf | 3.13 | Box score en PDF | Apache 2.0 |
| share_plus | 13.3 | Menú de compartir del sistema | BSD |
| uuid | 4.6 | Identificadores | MIT |
| Fuentes: Fraunces, Manrope | — | Identidad visual | OFL |
| Roboto (solo para el PDF) | — | Texto del PDF | Apache 2.0 |

Las versiones exactas están en `pubspec.lock`.

## 5. El dominio deportivo (la parte que "no puede fallar")

- **Fórmulas:** AVG = H/AB; OBP = (H+BB+HBP)/(AB+BB+HBP+SF); SLG = TB/AB;
  OPS = OBP+SLG. Sin datos se muestra "—", nunca `.000`.
- **Resultados:** 11 de turno (1B, 2B, 3B, HR, BB, K, Out, Error, HBP, SF, FC) y 2
  de corredor (SB, CS) que **no son turno al bat**.
- **Reglas de la liga:** 7 entradas, 10 bateadores, sin bateador designado, robos,
  misericordia 15 carreras (3.ª entrada completa) y 10 (5.ª).
- **Qué se probó:** reglas de avance en **todas las combinaciones de bases y
  outs**, cada resultado, los robos, la misericordia y las estadísticas contra
  cálculos hechos a mano. Cobertura de `captura/domain` 99.7 %, estadísticas
  98.1 %, juegos 100 %.

## 6. Seguridad (sección propia: es lo más distintivo)

**Amenaza considerada:** otra persona toma el teléfono (o copia sus archivos) y
quiere ver las estadísticas del equipo.

| Defensa | Cómo |
|---|---|
| Contraseña | PBKDF2-HMAC-SHA-256, 150 000 iteraciones, sal al azar; comparación en tiempo constante; verificada contra los vectores de la RFC 7914 |
| Fuerza bruta en la app | 5 intentos y luego esperas de 30 s a 1 h, **guardadas** (reiniciar no las salta) |
| Base cifrada | SQLite3 Multiple Ciphers (ChaCha20-Poly1305); la llave de 256 bits al azar **solo se guarda envuelta** con la contraseña y con el código de recuperación |
| Cambiar contraseña | Solo vuelve a envolver la misma llave: no se recifra la base |
| Recuperación | Código de 80 bits que se muestra una vez; sin él no hay recuperación (sin nube) |
| Entrada rápida | La llave también vive en el Keystore, en una llave AES que **exige el PIN en cada uso** |
| Vista previa | Cubierta en "apps recientes" y marca de ventana segura en Android |
| Sesión | Solo en memoria; bloqueo automático configurable |

**Límites que hay que decir en el reporte:** la fuerza bruta **sin conexión** sobre
una copia de `acceso.json` solo la frena el costo del hash (conviene una
contraseña larga); con la app abierta la llave está en memoria; quien conozca el PIN
del teléfono puede abrir la app si activó la entrada rápida; iOS sin verificar.

## 7. Proceso: las etapas

| Etapa | Qué se hizo | Documento |
|---|---|---|
| 1–3 | Requisitos, entorno y revisión de Skills | — |
| 4 | Sistema de diseño | `decisiones/0001` |
| 5 | Plan de arquitectura | `plan-etapa-5.md` |
| 6a–6j | Implementación: fundaciones, lógica, equipo, juegos, captura, estadísticas, exportar, resultados extra, cuenta y ajustes, reglas y robos | `decisiones/0002`–`0011` |
| 7 | Revisión visual (31 pantallas × 5 configuraciones) | `revision/etapa-7` |
| 8 | Pruebas | `revision/etapa-8` |
| 9 | Optimización | `revision/etapa-9` |
| 10 | Revisión final | `revision/etapa-10` |

**Hallazgos que valen una anécdota técnica** (buenos para "lecciones aprendidas"):

- Un control útil en el emulador **no se veía en el teléfono real** (menos alto):
  hay que probar en el tamaño del teléfono real.
- Un ciclo entre dos piezas (la cuenta necesitaba la base para cifrarla y la base
  necesitaba la cuenta para su llave) pasaba todas las pruebas automáticas porque
  ahí la base se sustituye; solo falló en el dispositivo.
- La guía de contraste de Flutter marcó 72 avisos falsos por el suavizado del
  texto chico; se midió sobre los píxeles (6.35 y 5.71 reales).
- Una prueba nueva destapó un error latente: el archivo de la cuenta devolvía el
  valor anterior tras guardar.

## 8. Resultados (cifras para la sección de evaluación)

| Medida | Valor |
|---|---|
| Pruebas automáticas | 639 + prueba de integración de punta a punta |
| Cobertura de líneas | 92.3 % |
| Código | 19 563 líneas (134 archivos) y 14 069 de pruebas (45 archivos) |
| Tamaño de la app (release arm64) | 23.2 MB |
| Tiempo de entrar con contraseña (hash real, compilado) | 0.66 s |
| Cuadros lentos al capturar 60 turnos (emulador, profile) | 3 de 93 |
| Accesibilidad | 0 fallas de área táctil y etiquetas en 31 pantallas × 5 configuraciones |
| Contraste del texto atenuado (medido) | 5.71:1 a 6.35:1 (mínimo AA: 4.5) |
| Permisos | Solo `USE_BIOMETRIC`; **sin internet** |

## 9. Limitaciones y trabajo futuro

Ver `revision/etapa-10-informe-final.md`, secciones "Riesgos" y "Propuestas
pendientes": respaldo, nube, comparador, sugeridor de alineación, jugadas sin turno
al bat, SB y CS en el box score, iOS y medición en teléfono real.

## 10. Glosario deportivo (por si el lector no conoce el béisbol)

| Sigla | Significa |
|---|---|
| AB | Turno oficial al bat |
| H | Hit |
| AVG | Promedio de bateo (H/AB) |
| OBP | Porcentaje de embasarse |
| SLG | Porcentaje de slugging (bases totales/AB) |
| OPS | OBP + SLG |
| BB | Base por bolas |
| K | Ponche |
| HBP | Bateador golpeado |
| SF | Elevado de sacrificio |
| FC | Jugada de selección (el bateador llega porque la defensa eligió a otro corredor) |
| SB / CS | Base robada / out al intentar robar |
| RBI | Carrera impulsada |

## 11. Evidencia gráfica disponible

- Capturas de las pantallas: `docs/revision/etapa-7/` (y las 31 se regeneran con
  `REVISION_VISUAL=1 flutter test test/revision_visual`).
- Diagramas: `docs/diagramas/`.
- Tiempos de cuadro: `build/rendimiento_*.timeline_summary.json` (se regeneran con
  el comando de la etapa 9).
