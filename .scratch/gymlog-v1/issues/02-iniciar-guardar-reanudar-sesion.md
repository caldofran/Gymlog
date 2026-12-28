# 02: Iniciar, guardar y reanudar una sesión

**Status:** resolved

**Qué construir**

Empezar el entrenamiento previsto desde Hoy, registrar series con carga, recuperar una sesión interrumpida y finalizar con una nota.

**Blocked by:** 01 · Abrir Hoy con la rutina inicial

- [x] Iniciar el día previsto crea una sola sesión en curso y guarda su hora de inicio, fecha real, fecha prevista y prescripción efectiva. Hoy ofrece **Reanudar sesión** mientras siga abierta.
- [x] La sesión muestra ejercicios ordenados, filas previstas, objetivos de repeticiones o segundos y RIR cuando corresponda. El rumano y la búlgara usan RIR 3 los primeros 14 días naturales desde la activación inicial y RIR 2 a partir del día 15; cada sesión conserva el objetivo efectivo.
- [x] En una serie bilateral con carga, 82,5 y 82.5 se interpretan como el mismo peso. Se admite 0 kg y se distingue de vacío. Las repeticiones son enteros positivos y el RIR admite un entero no negativo o vacío.
- [ ] Cada fila se guarda explícitamente. Tras guardar 82,5 kg y RIR 0 y cerrar la app sin red, se recuperan ambos valores, los campos pendientes y la misma sesión activa. Verificar la recuperación también reabriendo un almacén local de prueba.
- [x] Se puede omitir una fila o las pendientes de un ejercicio. Finalizar con filas pendientes pide confirmación y marca como omitidas las que carecen de ejecución guardada. La sesión finalizada muestra la hora de inicio, la hora de fin y la nota opcional.
- [ ] Descartar con datos de ejecución guardados requiere confirmación. Tras descartar, Hoy permite iniciar otra sesión. Controles, campos, estados y acciones son accesibles con VoiceOver.

## Comments

Integrado en `codex/gymlog-v1` con `e83cf3a` y consolidado en `9de5680`. TrainingSessionTests y SessionUITests verifican el guardado, la reapertura de una sesión con sus borradores y su finalización.

Quedan por comprobar el modo avión y VoiceOver con un iPhone físico.
