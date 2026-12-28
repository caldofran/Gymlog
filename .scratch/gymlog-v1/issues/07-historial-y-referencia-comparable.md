# 07: Consultar el progreso y recuperar la última referencia

**Status:** resolved

**Qué construir**

Entender cómo evoluciona cada variante, consultar lo entrenado esa semana y recuperar el último registro que corresponde al ejercicio del día.

**Blocked by:** 06 · Editar y versionar el plan activo

- [x] La lista de ejercicios muestra fecha y carga recientes y enlaza al detalle. El detalle muestra el historial y un gráfico Swift Charts por fecha real, con series previstas y completadas, filtro por día del plan y equivalentes textuales accesibles.
- [x] La variante con carga usa la serie de trabajo completa de mayor peso y más repeticiones en caso de empate. Sin carga, usa el mejor número de repeticiones o segundos. Por lado, muestra la mejor ejecución de cada lado dentro de filas completas e identifica el lado que queda por debajo del objetivo si corresponde.
- [x] El resumen semanal presenta sesiones con al menos una serie de trabajo completa, series de trabajo completas y notas. Las series adicionales completas y las sesiones extra se incluyen. Las series de calentamiento y las incompletas se pueden consultar en el registro.
- [x] Las apariciones de lunes y miércoles de una variante pueden compartir gráfico y conservar referencias y cargas independientes. Al cambiar a otra máquina se muestra el historial de su variante; al volver a la anterior se recupera la referencia de esa aparición y variante.
- [x] En sesión, la referencia procede de la sesión finalizada, programada y ordinaria más reciente por hora de inicio real, con al menos una serie de trabajo completa de esa aparición y variante. Se muestra aparte de la carga fijada en el plan. Las sesiones extra aparecen etiquetadas en el gráfico y quedan fuera de la referencia.
- [x] Sin carga fijada, se propone el peso más alto de las filas completas del último registro comparable. Si se registraron cargas distintas por lado, se muestran ambos lados y la propuesta queda vacía. Sin referencia ni carga fijada, el campo empieza vacío. Recuperar la referencia rellena una fila editable con guardado explícito.
- [ ] Verificar gráfico, filtros y resumen desde la app, incluidos un registro por lado, uno por tiempo, un empate de carga y una sesión extra. Revisar VoiceOver y texto grande en el detalle.

## Comments

Integrado en `codex/gymlog-v1` con `9dccf0e` y consolidado en `9de5680`. HistoryTests y HistoryUITests verifican el resumen, los filtros, la referencia y el acceso al registro. La revisión final limita la recuperación de la referencia a los datos de carga.

Quedan por comprobar VoiceOver y texto grande en el detalle con un iPhone físico.
