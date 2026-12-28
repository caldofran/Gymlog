# 11: Avisar de una caída sostenida del rendimiento

**Status:** resolved

**Qué construir**

Entender cuándo el rendimiento baja en sesiones comparables y abrir el historial o el plan para decidir cómo responder.

**Blocked by:** 10 · Evaluar y confirmar una subida de carga

- [x] Tres sesiones programadas y ordinarias consecutivas de una aparición, ordenadas por inicio real, se comparan si coinciden variante, carga, cantidad de series, rango y objetivo de RIR. Todas las filas previstas están completas y sus RIR se encuentran dentro del objetivo.
- [x] La suma usa solo las repeticiones de las filas previstas y el menor número de repeticiones por fila en una variante por lado. Con 24, 23 y 22, se muestra **Revisar recuperación o carga** con las fechas y los totales. Un empate o una recuperación entre sesiones queda fuera de esa condición.
- [x] Una sesión ordinaria intermedia incompleta o incompatible reinicia la secuencia. Intercalar una sesión extra o de descarga permite conservarla. Editar o eliminar un registro actualiza el aviso cuando cambia el resultado.
- [x] Cuando coinciden aviso y sugerencia de subida, se prioriza el aviso. Desde él se accede a las sesiones y al ajuste manual de descanso, carga o series.
- [x] La opción de revisar el bloque a las 4–6 semanas lleva al historial acumulado. Verificar la secuencia, sus interrupciones y la prioridad con Swift Testing, y el recorrido del aviso desde la app.

## Comments

Integrado en `codex/gymlog-v1` con `aeaa522` y consolidado en `9de5680`. ProgressionTests y ProgressionUITests verifican las secuencias comparables, la prioridad del aviso y el acceso al historial del bloque, también para una plancha.
