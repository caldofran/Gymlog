# 09: Programar y entrenar una semana de descarga

**Status:** resolved

**Qué construir**

Marcar una semana de descarga, ajustar sus objetivos y volver automáticamente a la prescripción ordinaria al terminarla.

**Blocked by:** 07 · Consultar el progreso y recuperar la última referencia

- [x] La vista semanal permite marcar o desmarcar manualmente la semana local actual o una futura, de lunes a domingo. Hoy y el calendario muestran **Descarga** cuando corresponde.
- [x] Por aparición se pueden ajustar de forma independiente series, carga sugerida y RIR. Los campos sin ajuste usan la prescripción ordinaria aplicable. Se puede reducir la prensa de tres a dos series con RIR 4.
- [x] Al iniciar, la fecha real determina la descarga y sus ajustes. Una sesión adelantada fuera de la semana marcada usa la prescripción ordinaria aunque cubra una fecha prevista de descarga. Las sesiones ya iniciadas conservan sus objetivos tras editar o desmarcar la semana.
- [x] La sesión descargada aparece etiquetada en historial y gráfico y sus dos series cuentan en el resumen semanal. La referencia comparable sigue siendo la de una sesión programada ordinaria.
- [x] La semana siguiente recupera las tres series ordinarias de prensa y la referencia previa. Verificar el flujo en la app y probar los límites de semana con fechas locales controladas.

## Comments

Integrado en `codex/gymlog-v1` con `3af3848` y consolidado en `9de5680`. DeloadTests y DeloadUITests verifican los límites de semana, la prescripción fijada y el regreso a los objetivos ordinarios. Sin ajuste de carga se hereda el objetivo ordinario.
