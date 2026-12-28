# 15 · Mostrar el motivo de la última sugerencia en el historial

Status: resolved

La sección 4 pide mostrar la última sugerencia con su motivo. Tras confirmar o descartar la subida desaparecía el motivo.

- Conservar la explicación de la decisión aplicable sin volver a ofrecer confirmarla.
- Respetar correcciones, caducidad y avisos.

## Comments

La prueba de interfaz reprodujo la pérdida del motivo tras confirmar. El historial ya muestra la evidencia, y una corrección que invalida la subida la retira y activa el aviso. ProgressionTests también verifica el descarte y la caducidad. Pasaron las pruebas específicas y la revisión independiente en iOS 27.3.
