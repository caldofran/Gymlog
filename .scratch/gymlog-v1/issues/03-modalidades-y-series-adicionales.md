# 03: Registrar por lado, por tiempo y series adicionales

**Status:** resolved

**Qué construir**

Registrar el entrenamiento con los datos que requiere cada variante, incluidos lados, tiempo, calentamiento y trabajo adicional.

**Blocked by:** 02 · Iniciar, guardar y reanudar una sesión

- [x] Una serie por lado permite guardar y copiar datos entre izquierda y derecha, y acepta cargas distintas cuando corresponda. Una búlgara de 12/10 cuenta como una serie al completar los dos lados. Si se anota un solo RIR, representa el lado más exigido.
- [x] Reabrir conserva un lado ya guardado. Finalizar con solo un lado guarda la fila como **Incompleta**, visible en el registro y excluida del volumen.
- [x] Una plancha de 40 s y las variantes de peso corporal sin carga externa se guardan sin kilos. Los segundos completados deben ser enteros positivos.
- [x] La unidad explica qué representan los kilos. El equipo explícito trae una convención precargada. En una variante ambigua, se elige antes del primer registro con carga y se reutiliza en las demás apariciones de esa variante.
- [x] Copiar la serie anterior rellena campos editables; el usuario revisa los valores y guarda la fila explícitamente.
- [ ] Añadir una serie de trabajo completa aumenta el volumen realizado. El calentamiento queda etiquetado en el registro y excluido del volumen de trabajo. Los lados, unidades y estados se pueden identificar con VoiceOver.

## Comments

Integrado en `codex/gymlog-v1` con `60d8e67` y consolidado en `9de5680`. SeriesModalitiesTests y SeriesModalitiesUITests verifican el registro por lado, la copia editable y la reapertura. Las pruebas de operaciones cubren también el registro por tiempo, las convenciones y el volumen.

Queda por comprobar VoiceOver con un iPhone físico.
