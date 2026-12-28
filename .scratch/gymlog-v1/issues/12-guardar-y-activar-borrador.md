# 12: Guardar y activar un borrador de rutina

**Status:** resolved

**Qué construir**

Preparar una futura rutina mientras se sigue entrenando con la activa y revisar los cambios que se combinarán al activarla.

**Blocked by:** 10 · Evaluar y confirmar una subida de carga

- [x] Un borrador nace de la versión activa, se puede editar y guardar para reanudarlo tras cerrar la app. Hasta su activación, las sesiones nuevas siguen usando el plan activo.
- [x] Al activar, se comparan borrador y rutina vigente con su versión de origen. Un cambio compatible, como un descanso editado solo en la rutina activa, se incorpora. Si ambos cambiaron el mismo dato a valores incompatibles, el usuario elige antes de activar.
- [x] Si una carga confirmada después de guardar el borrador difiere de la carga que se activaría, se muestran ambas y se pide una elección explícita para cada aparición afectada.
- [x] Confirmar la activación crea una versión activa con los cambios resueltos. Las sesiones en curso y finalizadas conservan su prescripción efectiva.
- [x] Probar desde la app el guardado y la reanudación del borrador, la incorporación de un cambio compatible y la resolución de un conflicto de carga. Verificar la comparación de las tres versiones con Swift Testing.

## Comments

Integrado en `codex/gymlog-v1` con `6c9acf2` y consolidado en `9de5680`. PlanDraftTests y PlanDraftUITests verifican el guardado, la reanudación, la incorporación del descanso compatible y la resolución de cargas. El incremento compartido de una variante se resuelve una sola vez.
