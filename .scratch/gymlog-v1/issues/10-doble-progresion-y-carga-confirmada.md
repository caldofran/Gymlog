# 10: Evaluar y confirmar una subida de carga

**Status:** resolved

**Qué construir**

Consultar una recomendación explicada tras entrenar y decidir qué carga se usará en futuras sesiones de la misma aparición y variante.

**Blocked by:** 08 · Corregir o eliminar sesiones finalizadas; 09 · Programar y entrenar una semana de descarga

- [x] Evaluar ejercicios con carga y rango de repeticiones en sesiones finalizadas, programadas y ordinarias. Usar la prescripción efectiva y las filas de trabajo previstas. Las series adicionales, el calentamiento, las sesiones extra y las de descarga quedan fuera de esta evaluación.
- [x] Una fila prevista incompleta u omitida, RIR real u objetivo ausente, cargas mixtas entre series o cargas distintas por lado producen **Datos insuficientes para sugerir una subida**. Con datos suficientes, si una fila o lado queda por debajo del tope de repeticiones, o una serie tiene RIR inferior al mínimo, mostrar **Mantener y acumular repeticiones**.
- [x] Con objetivo 3×8–12, RIR 2 y paso de 2,5 kg, 12/12/12 a 80 kg y RIR 2 propone 82,5 kg. RIR 3 con objetivo 1–2 también puede permitir una subida. La propuesta explica las series, repeticiones, carga y RIR. Sin incremento configurado para la variante, pide el siguiente peso disponible.
- [x] El usuario puede revisar, descartar o confirmar la propuesta. Confirmar fija la carga para sesiones ordinarias nuevas de esa aparición y variante. Las otras apariciones conservan sus cargas y se distingue la carga fijada de la realizada.
- [x] Una sesión comparable nueva o una corrección actualiza el resultado pendiente. Cambiar variante u objetivos de series, repeticiones o RIR hace caducar la propuesta anterior. Si una corrección o eliminación invalida la sugerencia que motivó la carga vigente, se muestra un aviso y se conserva la carga confirmada.
- [x] Probar los resultados con Swift Testing desde las operaciones de la app, y verificar al menos el recorrido de confirmación y el aviso por corrección desde la interfaz.

## Comments

Integrado en `codex/gymlog-v1` con `a97a48e` y consolidado en `9de5680`. ProgressionTests y ProgressionUITests verifican la propuesta, la confirmación de 82,5 kg y el aviso tras corregir. La revisión final retira la propuesta anterior al omitir toda la aparición en una nueva sesión ordinaria.
