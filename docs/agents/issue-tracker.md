# Gestor de incidencias local

- Usa un directorio `.scratch/<funcionalidad>/` por funcionalidad. Publica la especificación como `spec.md` y guarda cada ticket en `issues/<NN>-<nombre>.md`, con numeración desde `01`.
- Registra el triaje en una línea `Status:` cerca del inicio de la especificación o el ticket. Consulta `triage-labels.md` para elegir el valor.
- Añade los comentarios al final del archivo, bajo `## Comments`. Para recuperar un ticket, usa su ruta o busca su número en la funcionalidad correspondiente.

## Wayfinder

- Guarda el mapa en `.scratch/<esfuerzo>/map.md` y cada ticket hijo en `issues/<NN>-<nombre>.md` dentro del mismo esfuerzo.
- Indica `Type: research`, `prototype`, `grilling` o `task` en cada ticket hijo. Registra los bloqueos mediante `Blocked by: NN, NN`.
- Toma el primer ticket abierto, desbloqueado y sin reclamar por orden numérico. Marca `Status: claimed` al tomarlo y `Status: resolved` al terminar.
- Al resolverlo, añade la respuesta bajo `## Answer` y enlázala desde el mapa con un resumen de la decisión.
