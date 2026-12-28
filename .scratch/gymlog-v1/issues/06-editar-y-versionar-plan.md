# 06: Editar y versionar el plan activo

**Status:** resolved

**Qué construir**

Adaptar la rutina activa y ver los cambios en las próximas sesiones, con los objetivos y las variantes históricas disponibles para consultar.

**Blocked by:** 03 · Registrar por lado, por tiempo y series adicionales; 05 · Gestionar fechas previstas y sesiones extra

- [x] El editor permite cambiar el día semanal, añadir, eliminar y reordenar ejercicios, y editar variante, modalidad o convención mediante la variante correspondiente, series, repeticiones o segundos, RIR, descanso y carga sugerida.
- [x] Guardar un cambio activa una nueva versión para sesiones nuevas. Una sesión iniciada o finalizada conserva su fecha asignada, sus variantes y su prescripción efectiva. Se puede editar el plan y reanudar la sesión en curso con sus objetivos anteriores.
- [x] Reordenar o editar una aparición conserva su identidad. Cambiar una máquina o convención ya registrada asigna otra variante a esa aparición y mantiene separadas las cargas de cada variante. La elección de variante se hace en el plan.
- [x] Si el martes se mueve Fuerza 1 del lunes al jueves, el lunes pasado conserva su programación y el jueves toma los objetivos vigentes. Si el lunes futuro ya se cubrió el domingo, se conserva esa fecha y un cambio a martes empieza la semana siguiente.
- [x] Se puede cubrir una fecha pasada de un día que sigue activo con la prescripción vigente al iniciar. Un día eliminado queda visible en el calendario con su estado histórico y sin acción para iniciar una sesión para esa fecha.
- [x] Verificar desde el editor y la sesión el efecto de la nueva versión y los casos de calendario con fechas controladas.

## Comments

Integrado en `codex/gymlog-v1` con `f27a085` y consolidado en `9de5680`. PlanVersionTests y PlanEditorUITests verifican el editor, la reapertura del almacén, la prescripción histórica y los cambios de agenda con fechas protegidas.
