# 0013 · Cuenta y base de datos en la nube (Firebase)

Estado: implementado, con 686 pruebas en verde. Comprobado el 2026-12-08 en un
Galaxy A55 con una cuenta real: se conectó una cuenta que ya existía y los datos
llegaron a Firestore (perfil y las ocho colecciones). **Falta comprobar con una
cuenta real la descarga al iniciar sesión en otro teléfono** (solo está cubierta por
pruebas automáticas).

## Lo que se pidió

Registro e inicio de sesión contra una base de datos (Supabase o Firebase) que
guarde lo necesario. Elegido por el usuario: guardar **todo el equipo** en la nube.

## Por qué Firebase

- El plan gratis no pausa el proyecto por inactividad (Supabase sí): la app sigue
  funcionando semanas después de entregarla.
- Firestore guarda en el teléfono lo que no pudo subir y lo envía solo al volver la
  señal, que es justo lo que necesita una app que se usa en el campo.

Proyecto `lineupiq-a601a` (organización de la escuela), plan Spark, sin Google
Analytics ni Gemini. Authentication con correo y contraseña; Firestore en `nam5` en
modo producción.

## Cómo quedó

- **Una sola contraseña:** la de la cuenta en la nube es la misma que abre la app y
  cifra la base del teléfono (esa parte no cambió: bloqueo, PIN, respaldo).
- **La base del teléfono manda.** El sincronizador sube solo lo que cambió (por fecha
  de actualización) poco después de cada cambio. En un teléfono nuevo, al iniciar
  sesión, baja todo antes de crear la cuenta local (que lo cifra).
- **Estructura:** `usuarios/{uid}` (perfil) y debajo `equipos`, `temporadas`,
  `jugadores`, `juegos`, `asistencias`, `alineaciones` (con su orden al bat dentro),
  `turnos` y `carrerasRival`. Mismos nombres de campo que la base local.
- **Reglas** (`firestore.rules`): cada persona solo lee y escribe bajo su `uid`.
- **Olvidé mi contraseña:** correo de Firebase; después se vuelve a entrar y se
  descargan los datos (la base local estaba cifrada con la anterior).
- **Salir de la cuenta:** sube lo pendiente (si no hay señal, no borra nada) y deja
  el teléfono como recién instalado.
- **Cuentas que ya existían** (solo en el teléfono): Ajustes › Cuenta en la nube ›
  Conectar; usa la misma contraseña y sube todo.

## Límites

- Pensado para **un teléfono a la vez**: si dos teléfonos editan con la misma cuenta,
  no se mezclan los cambios ni se bajan solos; solo al iniciar sesión en uno nuevo.
- Los datos en Firestore **no van cifrados de extremo a extremo**: los protegen las
  reglas y la cuenta; quien administre el proyecto (o la organización de la escuela)
  puede verlos en la consola.
- La clave de API de Firebase va en el código: no es un secreto (identifica al
  proyecto), pero GitHub puede avisar de ella.
- La app ahora pide permiso de internet.
- Sin probar en iOS.
