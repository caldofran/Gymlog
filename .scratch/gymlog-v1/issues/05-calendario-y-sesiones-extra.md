# 05: Gestionar fechas previstas y sesiones extra

**Status:** resolved

**Qué construir**

Adelantar, retrasar o repetir un día del plan y ver claramente cuándo se entrenó y qué fecha prevista quedó cubierta.

**Blocked by:** 02 · Iniciar, guardar y reanudar una sesión

- [x] La vista semanal muestra fechas previstas, sesiones realizadas y **Sin registro** en fechas pasadas sin cubrir. Las sesiones finalizadas se pueden abrir desde su fecha real.
- [x] Al iniciar otro día del plan, se propone su fecha de la semana actual y se puede elegir otra fecha pendiente del mismo día del plan, incluso de otra semana.
- [x] Entrenar el domingo para cubrir el lunes conserva ambas fechas: la sesión aparece el domingo y el lunes indica cuándo se realizó. La fecha real se conserva para atribuir el volumen y los ajustes de esa semana.
- [x] Iniciar reserva la fecha prevista. Finalizar con al menos una serie de trabajo completa la cubre. Descartar o finalizar sin series de trabajo completas la deja libre y, si la sesión se finalizó, su registro incompleto se puede consultar.
- [x] Repetir un día que ya está cubierto crea una sesión marcada **Extra**, sin cubrir otra fecha. Se puede consultar desde el día en que se hizo.
- [x] Verificar desde la app la asignación, la reserva, la liberación y el cruce de semana con fechas locales controladas.

## Comments

Integrado en `codex/gymlog-v1` con `c6fe843` y consolidado en `9de5680`. CalendarTests y CalendarUITests verifican las reservas, su liberación y el entrenamiento de domingo que cubre el lunes siguiente. La revisión final evita que una corrección antigua vuelva a ocupar una fecha reasignada.
