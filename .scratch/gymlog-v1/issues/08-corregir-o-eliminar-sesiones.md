# 08: Corregir o eliminar sesiones finalizadas

**Status:** resolved

**Qué construir**

Rectificar un entrenamiento finalizado y comprobar que el calendario, el progreso y las referencias reflejan el registro corregido.

**Blocked by:** 07 · Consultar el progreso y recuperar la última referencia

- [x] Desde el historial se pueden corregir kilogramos, repeticiones, segundos, RIR, lados, omisiones y nota de una sesión finalizada con las mismas validaciones de registro.
- [x] La edición conserva fecha real, fecha prevista, variante y prescripción efectiva de inicio. Confirmar una eliminación quita el entrenamiento; cancelar conserva el registro.
- [x] Corregir o eliminar actualiza los gráficos, el volumen semanal, la lista de ejercicios y la referencia comparable de las apariciones y variantes afectadas.
- [x] Corregir una sesión hasta dejarla sin trabajo completo conserva los datos parciales y libera la fecha prevista. Eliminar la sesión que cubría una fecha también la libera.
- [x] Probar la corrección y la eliminación desde la app y comprobar en un almacén local reabierto que el historial y los resultados recalculados siguen siendo coherentes.

## Comments

Integrado en `codex/gymlog-v1` con `e2c9bbd` y consolidado en `9de5680`. SessionCorrectionTests y SessionCorrectionUITests verifican las correcciones, la confirmación de eliminación, su efecto en historial y calendario, y la reapertura del almacén.
