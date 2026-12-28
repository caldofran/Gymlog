# Gymlog v1 · Registro de fuerza y progresión

Status: resolved

## Problema

Durante el entrenamiento necesito registrar las series con rapidez y poder retomar la sesión si cierro la app. Al volver al gimnasio quiero saber qué hice la última vez con el mismo equipo y qué carga me propuse usar. Si adelanto un entrenamiento, cambio de máquina o hago una semana de descarga, necesito que el historial muestre lo que realmente hice y que las sugerencias se basen en sesiones comparables. Quiero decidir cuándo cambiar la carga o el plan con los datos a la vista.

## Solución

Una app nativa para iPhone, en español y en kilogramos, con una rutina inicial de tres días y datos locales. Desde **Hoy** se inicia o reanuda una sesión, se registran series y descansos y se guarda el resultado. El calendario distingue la fecha prevista de la fecha real. El historial muestra el progreso por variante, y la app explica las sugerencias de carga y los avisos de revisión. El usuario decide si los aplica y puede preparar cambios en un borrador antes de activar una nueva versión del plan.

## Historias de usuario

1. Como usuario, quiero abrir la app sin cuenta y sin conexión, para poder entrenar con el teléfono en modo avión.
2. Como usuario, quiero encontrar mi rutina de tres días precargada, para empezar con un plan desde la primera apertura.
3. Como usuario, quiero ver en Hoy los ejercicios, las series y la duración estimada, para saber qué me espera antes de comenzar.
4. Como usuario, quiero ver los días previstos, las descargas y las sesiones pasadas en la vista semanal, para orientarme en el calendario.
5. Como usuario, quiero ver **Sin registro** en las fechas pasadas sin cubrir, para distinguir lo previsto de lo realizado.
6. Como usuario, quiero elegir qué fecha pendiente cubre una sesión adelantada o retrasada, incluso de otra semana, para conservar la agenda original.
7. Como usuario, quiero ver el entrenamiento en el día en que lo hice y su cobertura en el día previsto, para entender ambos al consultar el calendario.
8. Como usuario, quiero repetir un día ya cubierto como sesión extra, para registrar ese trabajo y verlo en el volumen semanal.
9. Como usuario, quiero reanudar la única sesión abierta con sus series, datos parciales y descanso, para continuar donde me quedé.
10. Como usuario, quiero ver el orden de ejercicios, los objetivos y la última referencia comparable, para empezar cada ejercicio con el contexto necesario.
11. Como usuario, quiero registrar kilos con coma o punto y distinguir un cero de un campo pendiente, para introducir el peso correctamente.
12. Como usuario, quiero registrar repeticiones o segundos según el ejercicio, para anotar tanto una prensa como una plancha.
13. Como usuario, quiero registrar el RIR de forma opcional, para distinguir un esfuerzo de RIR 0 de una medición que no hice.
14. Como usuario, quiero guardar cada lado de un ejercicio y poder copiar los valores al otro, para registrar diferencias reales con pocos toques.
15. Como usuario, quiero saber si los kilos representan el peso total, la carga de la máquina o el peso por mancuerna, para interpretar el historial correctamente.
16. Como usuario, quiero elegir la convención la primera vez cuando el equipo es ambiguo, para reutilizarla en todas las apariciones de la variante.
17. Como usuario, quiero copiar la serie anterior o recuperar la última carga comparable en una fila editable, para revisar los valores antes de guardarlos.
18. Como usuario, quiero añadir series de trabajo, para registrar el volumen que realmente hice.
19. Como usuario, quiero anotar las series de calentamiento con su propia etiqueta, para conservar la preparación y consultar el volumen de trabajo por separado.
20. Como usuario, quiero omitir una serie o las pendientes de un ejercicio, para reflejar cómo transcurrió la sesión.
21. Como usuario, quiero que el descanso empiece al completar una serie de trabajo, incluidos los dos lados si corresponde, para concentrarme en entrenar.
22. Como usuario, quiero ajustar, pausar, reanudar o descartar el descanso y recibir un aviso si doy permiso, para manejar el tiempo entre series.
23. Como usuario, quiero confirmar el cierre si quedan series pendientes y conservar lo que registré parcialmente, para revisar después tanto el trabajo completo como el incompleto.
24. Como usuario, quiero guardar una nota junto al inicio y fin, para recordar circunstancias de ese entrenamiento.
25. Como usuario, quiero descartar una sesión que inicié por error, con confirmación si guardé datos de ejecución, para volver a dejar disponible la fecha prevista.
26. Como usuario, quiero corregir cargas, repeticiones, segundos, RIR, omisiones y notas de sesiones finalizadas, para que el historial y las sugerencias reflejen lo que hice.
27. Como usuario, quiero poder eliminar una sesión tras confirmarlo, para quitar un registro erróneo y liberar su fecha prevista cuando corresponda.
28. Como usuario, quiero encontrar la fecha y carga recientes de cada ejercicio, para abrir su historial sin recorrer el calendario.
29. Como usuario, quiero consultar un gráfico por fecha real y ver cuántas series hice, para interpretar el rendimiento de cada sesión.
30. Como usuario, quiero ver por separado el rendimiento de cada lado y saber qué lado limita la progresión, para detectar diferencias.
31. Como usuario, quiero filtrar el historial por variante y por día del plan, para comparar el mismo equipo y distinguir apariciones con objetivos distintos.
32. Como usuario, quiero ver el total semanal de sesiones completadas, series de trabajo y notas, para revisar cuánto entrené.
33. Como usuario que usa VoiceOver o tamaños grandes de texto, quiero consultar y registrar los mismos datos, para completar el flujo con mis ajustes de accesibilidad.
34. Como usuario, quiero distinguir la carga que confirmé de la que realicé en la última sesión comparable, para saber qué había decidido y qué hice.
35. Como usuario, quiero recuperar una carga de referencia cuando todavía no he fijado una, para empezar con un valor basado en mi última sesión comparable.
36. Como usuario, quiero saber cuándo los datos permiten subir carga, cuándo conviene mantenerla y cuándo falta información, para interpretar cada resultado.
37. Como usuario, quiero que una subida indique las series, las repeticiones, la carga y el RIR que la motivaron, para revisar la propuesta antes de aceptarla.
38. Como usuario, quiero usar un incremento configurado o indicar el siguiente peso disponible, para confirmar una carga que existe en mi gimnasio.
39. Como usuario, quiero revisar, descartar o confirmar la propuesta para una aparición concreta, para decidir la carga de las próximas sesiones de ese día.
40. Como usuario, quiero que una propuesta desactualizada caduque y que una corrección que invalide mi carga confirmada muestre un aviso, para saber cuándo debo revisar mi decisión.
41. Como usuario, quiero ver una señal de revisión tras dos bajadas consecutivas en tres sesiones comparables, para revisar el historial y decidir si ajusto descanso, carga o series.
42. Como usuario, quiero ver primero el aviso de caída cuando coincide con una propuesta de subida, para poder revisar el contexto antes de decidir.
43. Como usuario, quiero revisar el bloque de entrenamiento a las 4–6 semanas con los datos acumulados, para decidir el siguiente ajuste.
44. Como usuario, quiero marcar o desmarcar manualmente una semana de descarga actual o futura, para organizar cuándo la hago.
45. Como usuario, quiero ajustar series, carga y RIR solo para la descarga, para recuperar automáticamente mis objetivos ordinarios la semana siguiente.
46. Como usuario, quiero ver la descarga en el calendario y el historial y contar su volumen, para recordar el contexto y conservar el total realizado.
47. Como usuario, quiero editar los días, ejercicios, orden, variantes, objetivos, descansos y cargas del plan, para adaptar las próximas sesiones.
48. Como usuario, quiero que una sesión que ya empecé conserve la prescripción efectiva y las variantes, para interpretar después los datos con los objetivos que tenía al entrenar.
49. Como usuario, quiero que cambiar de máquina abra una referencia propia para la nueva variante y que volver a la anterior recupere su historial, para comparar condiciones equivalentes.
50. Como usuario, quiero guardar un borrador y retomarlo mientras sigo usando mi rutina activa, para preparar cambios sin afectar al siguiente entrenamiento.
51. Como usuario, quiero incorporar los cambios compatibles del plan activo y decidir cómo resolver conflictos y diferencias de carga al activar el borrador, para conservar mis ajustes recientes.

## Decisiones de implementación

### Plataforma y persistencia

- App nativa para iPhone con mínimo iOS 27.0 y validación en la versión pública estable vigente. La base acordada es Xcode 27.2, SDK iOS 27.2, compilador Swift 6.4.2 en modo Swift 6 e iOS público 27.2.1 al verificar la plataforma.
- Usar el proyecto nativo de Xcode con configuración JSON, SwiftUI, SwiftData local, Swift Charts y UserNotifications. Usar Swift Concurrency para operaciones asíncronas. La interfaz funciona sin conexión, en español y con kilogramos, tamaños de texto del sistema, VoiceOver y equivalentes textuales de los gráficos.
- Mantener identidades estables de días del plan, apariciones y variantes. Una versión fija su activación, agenda y prescripciones. Una sesión guarda las fechas, la versión, la prescripción efectiva, el estado y la nota. Las series guardan orden, tipo, estado, valores y lados. El borrador conserva su versión de origen y los cambios. Una carga confirmada a partir de una sugerencia conserva la referencia al registro que la motivó.

### Calendario y sesión

- Hoy abre o reanuda una sola sesión. Por defecto se propone la fecha prevista del día del plan en la semana en curso. Se puede elegir otra fecha pendiente del mismo día del plan. La fecha real es la fecha local de inicio y rige el historial, el volumen y la descarga, incluso si la fecha prevista pertenece a otra semana.
- Iniciar reserva la fecha prevista. Finalizar con al menos una serie de trabajo completa la cubre. Descartar, eliminar o corregir la sesión hasta dejarla sin series de trabajo completas libera la fecha. El historial conserva los datos de una sesión finalizada incompleta. Una repetición de un día ya cubierto es extra y suma al historial y al volumen.
- Las nuevas versiones rigen el calendario desde su activación y las fechas pasadas conservan su programación. Una fecha futura ya cubierta conserva su asignación y un cambio semanal para ese día se aplica a partir de la semana siguiente. Una sesión en curso conserva la fecha asignada. Se puede entrenar para una fecha anterior si su día del plan sigue activo, usando la prescripción vigente al iniciar. Una fecha pasada de un día eliminado queda visible con su estado histórico.
- Guardar al iniciar la prescripción efectiva y la marca de descarga. Las variantes se eligen en el plan. Durante una sesión se pueden registrar valores distintos de los objetivos, añadir series y omitir filas. Una corrección posterior puede cambiar valores, omisiones y nota. Fechas, variantes y prescripción son datos históricos de la sesión.
- Cada serie prevista tiene una fila con guardado explícito. Copiar solo rellena campos editables. El estado persistido incluye borradores y lados parciales. Con confirmación al finalizar, una fila pendiente sin datos de ejecución pasa a **Omitida**, y una con ejecución parcial a **Incompleta**. Pedir confirmación al descartar una sesión con datos guardados o eliminar una sesión finalizada.
- Aceptar cargas no negativas con coma o punto, repeticiones y segundos como enteros positivos y RIR opcional como entero no negativo. Una fila por lado cuenta como una serie al completar ambos lados. En una fila con RIR único se anota el del lado más exigido. Para ejercicios de peso corporal sin carga externa y para la plancha bastan los datos de ejecución de su modalidad.
- La convención de carga se precarga si el equipo es explícito y se elige antes del primer registro si es ambiguo. Un cambio de máquina o convención de una variante ya registrada se representa con otra variante. El descanso empieza con una serie de trabajo completa y usa una hora de fin persistida mientras está en marcha. Las notificaciones locales requieren el permiso del usuario.

### Historial, progresión y descarga

- Agrupar el gráfico por variante y permitir filtrar por día del plan. Vincular la carga y el registro comparable a la combinación de aparición y variante. Mantener la identidad de la aparición al reordenarla o cambiar su variante. Recuperar la referencia correspondiente al volver a la variante anterior.
- El gráfico muestra la serie de trabajo completa de mayor carga, con las repeticiones como desempate. En ejercicios sin carga muestra la mejor serie en repeticiones o segundos. En ejercicios por lado muestra la mejor serie completa de cada lado e indica qué lado queda bajo el objetivo cuando corresponde. Las series de trabajo añadidas completas cuentan en gráfico y volumen. Las de calentamiento quedan en el registro. El resumen semanal cuenta sesiones con trabajo completo, series de trabajo completas y notas.
- El último registro comparable proviene de la sesión programada, ordinaria y finalizada más reciente por inicio real con al menos una serie de trabajo completa de esa aparición y variante. Mostrar por separado la carga fijada y la realizada. Sin carga fijada, proponer la mayor de ese registro. Con cargas distintas por lado, mostrar ambos valores y dejar la propuesta vacía. La primera sesión empieza sin carga cuando todavía carece de referencia y de carga fijada.
- Evaluar la doble progresión en ejercicios con carga y rango de repeticiones de sesiones programadas y ordinarias. Usar la prescripción efectiva y las filas de trabajo previstas. Si faltan datos obligatorios, una fila prevista está omitida o incompleta, falta el RIR real o el objetivo, o hay cargas distintas entre series o lados, mostrar **Datos insuficientes para sugerir una subida**. Con datos suficientes, proponer una subida si todas las filas y ambos lados alcanzan el tope de repeticiones y cada RIR alcanza el mínimo objetivo. En los demás casos con datos suficientes, mostrar **Mantener y acumular repeticiones**. En ejercicios sin carga o por tiempo, mostrar la evolución de repeticiones o segundos.
- Explicar la sugerencia con datos de la sesión. Aplicar el incremento configurado o pedir el siguiente peso disponible. Recalcular propuestas al registrar otra sesión comparable o corregir su base. Caducar la propuesta si cambia la variante o los objetivos de series, repeticiones o RIR. Confirmar fija la carga para esa aparición y variante en futuras sesiones ordinarias. Si una corrección invalida el motivo de una carga ya confirmada, mostrar un aviso y conservar la carga hasta otra decisión del usuario.
- La señal de revisión exige tres sesiones programadas y ordinarias consecutivas por inicio real de la aparición, con la misma variante, carga, cantidad de series, rango de repeticiones y objetivo de RIR. Todas las filas previstas deben estar completas y cada RIR dentro del objetivo. Sumar repeticiones previstas, usando el menor número de cada fila por lado. Mostrar fechas y totales si ambos descensos son estrictos. Una sesión programada y ordinaria incompatible o incompleta corta la secuencia. Las extras y de descarga se saltan. Si también procede subir carga, priorizar **Revisar recuperación o carga** y mantener accesible el ajuste manual.
- La descarga se marca manualmente para una semana local de lunes a domingo, actual o futura. Cada aparición puede tener ajustes opcionales de series, carga y RIR. Resolver y guardar los ajustes al iniciar según la fecha real. Etiquetar las sesiones de descarga y contar su volumen. Para referencias, doble progresión y avisos de caída, usar sesiones programadas ordinarias. Tras la descarga se retoman la prescripción y las referencias ordinarias.

### Plan y borrador

- Mantener una rutina activa. Guardar una nueva versión al cambiar la agenda, los ejercicios, las variantes, el orden, los objetivos, el descanso o la carga fijada. Las sesiones ya iniciadas conservan su prescripción efectiva.
- Activar el borrador comparando sus cambios con los de la rutina vigente respecto a la versión de origen. Incorporar cambios compatibles. Pedir una decisión si ambas versiones cambiaron el mismo dato de manera incompatible. Si una carga confirmada después de guardar el borrador difiere de la que se activaría, mostrar ambas y pedir una elección explícita.

## Decisiones de pruebas

- **Flujo de usuario.** Desde la app en Simulator, verificar instalación limpia, Hoy, calendario, inicio y reanudación, registro, descanso, historial, corrección, descarga y borrador. Automatizar recorridos representativos con XCTest y XCUIAutomation. Comprobar manualmente VoiceOver, tamaños de texto grandes y los equivalentes textuales del gráfico. Validar también en la versión pública de iOS vigente.
- **Operaciones de la app.** Con Swift Testing, ejecutar las mismas operaciones que usa la app para comprobar progresión, comparabilidad, fechas, cambios de plan y recuperación de datos. Para persistencia, guardar y reabrir un almacén local de prueba y comprobar el estado recuperado y sus resultados visibles. La interfaz y las operaciones de la app son los dos puntos de entrada acordados. El repositorio parte de documentación y todavía carece de código o pruebas previas que reutilizar.
- **Resultados observables.** Comprobar qué fecha queda cubierta, qué se recupera al reabrir, qué filas suman al volumen y qué propuesta o aviso se muestra. Usar fechas y horas controladas para el cambio de semana, la descarga y el descanso.
- **Registro y reanudación.** Guardar 82,5 kg y RIR 0, cerrar y reabrir sin red, y comprobar que se distinguen 0 y vacío. Verificar una búlgara de 12/10, una fila con un lado pendiente, una plancha de 40 s y una aproximación. Comprobar que el descanso unilateral empieza al completar ambos lados.
- **Calendario.** Cubrir el lunes entrenando el domingo y atribuir el volumen a la semana real. Repetir el día para verificar su clasificación como extra. Probar el cambio de horario tras adelantar una fecha, la eliminación de un día del plan y la liberación de una fecha al descartar, eliminar o corregir una sesión.
- **Progresión.** Verificar que 12/12/12 a 80 kg con RIR 2, objetivo 3×8–12 e incremento 2,5 kg produce 82,5 kg. Cubrir 12/12/11, RIR bajo o ausente, RIR 3 con objetivo 1–2, omisiones y cargas mixtas entre series o lados. Verificar que una corrección invalida una propuesta pendiente o genera un aviso si la carga se confirmó.
- **Revisión y descarga.** Verificar el aviso con totales 24, 23 y 22, la interrupción por una sesión ordinaria incompleta o incompatible, la continuidad al intercalar una extra o una descarga y la prioridad sobre una subida. Verificar la descarga de prensa de tres a dos series con RIR 4, su volumen semanal y la vuelta a la referencia ordinaria.
- **Versiones, variantes y borrador.** Comprobar que cambiar series, orden o máquina conserva la sesión anterior. Comparar apariciones de una misma variante en el gráfico y comprobar que mantienen cargas independientes. Activar un borrador con un descanso compatible y una diferencia de carga que requiera elección.

## Fuera de alcance

- Cuentas, sincronización entre dispositivos, copias de seguridad, exportación, Apple Health y Apple Watch.
- Sustitución de variantes dentro de una sesión y aplicación automática de cambios de carga, volumen o semanas de descarga.

## Notas

La rutina inicial se activa en la primera apertura, con historial y cargas iniciales vacíos. Fuerza 1 se programa el lunes para 80–95 min, Fuerza 2 el miércoles para 85–100 min y Fuerza 3 el viernes para 85–100 min. Las sesiones tienen 34, 34 y 33 series de trabajo, respectivamente. La rutina conserva el siguiente orden por bloques.

| Bloque | Fuerza 1 | Fuerza 2 | Fuerza 3 |
| --- | --- | --- | --- |
| Pierna | Prensa 3×8–12, extensión de cuádriceps 2×12–15, aductores en máquina 2×12–15 | Peso muerto rumano 3×8–10, curl femoral 2×10–15, prensa con pies altos 2×10–12 | Zancada búlgara 2×8–12 por pierna, extensión de cuádriceps 2×12–15, curl femoral 2×10–15 |
| Pecho | Press inclinado con mancuernas 2×8–12, press de pecho en máquina 2×8–12 | Press de pecho en máquina 4×8–12 | Press de pecho en máquina 3×8–12, press inclinado con mancuernas 2×8–12 |
| Espalda | Remo en polea 3×8–12, jalón neutro 2×10–12 | Remo con agarre cerrado 3×8–12, jalón 2×10–12 | Remo en T 3×8–12, remo en máquina 2×8–12 |
| Hombro | Press militar 3×8–12, elevaciones laterales 3×12–20 | Press militar 3×8–12, elevaciones laterales 3×12–20 | Press militar 3×8–12, elevaciones laterales 2×12–20 |
| Brazos | Bloque común | Bloque común | Bloque común |
| Abdomen y gemelos | Crunch 2×12–15, plancha 2×30–45 s | Crunch en polea 2×12–15, Pallof 2×10–12 por lado | Dead bug 2×8–12 por lado, gemelos 2×12–20 |

El bloque común de brazos incluye curl Bayesian 2×10–15, curl predicador 2×10–15, extensión de tríceps con cuerda 2×10–15 y extensión unilateral de tríceps 2×10–15 por lado. Una fila bilateral o una fila con ambos lados completos cuenta como una serie de trabajo.

Sugerir de 10 a 15 minutos de calentamiento. Precargar 150 segundos de descanso y RIR 2 para compuestos, y 90 segundos de descanso y RIR 1–2 para aislamientos. Los compuestos iniciales son las prensas, el rumano, la búlgara, los presses, los remos y los jalones. Los ejercicios de abdomen admiten RIR opcional sin objetivo inicial. El rumano y la búlgara empiezan en RIR 3 los primeros 14 días naturales desde la activación inicial y pasan a RIR 2 el día 15. Los objetivos y descansos se pueden editar.

La entrega incluye una app ejecutable en Simulator, pruebas de progresión y persistencia e instrucciones breves para compilarla y verificar los flujos de aceptación.

## Verificación de la entrega

Los doce tickets están integrados en `codex/gymlog-v1`. El árbol de producto verificado corresponde al commit `9de5680`. Pasaron 75 de 75 casos en iPhone 18 Pro con iOS 27.2, 91 ejecuciones al contar las pruebas parametrizadas, sin fallos ni omisiones. La compilación Release genérica para iOS también pasó.

La revisión de estándares y de especificación corrigió la asignación de fechas tras una corrección, el resultado de progresión tras omitir todo un ejercicio, la resolución de incrementos compartidos, la recuperación de carga y el acceso al historial del bloque. El [README](../../README.md) indica cómo compilar, ejecutar y comprobar los flujos.

Quedan pendientes las comprobaciones en un iPhone físico con iOS 27.2.1, incluidas VoiceOver, el modo avión, la entrega de avisos de descanso y el tamaño de texto en el detalle del gráfico. Simulator registró avisos de SwiftUI sobre dimensiones de vista en pruebas con el teclado, sin fallos de ejecución de la suite final.

## Revisión posterior de la v1

La [revisión en iOS 27.3](revision.md) distingue las funciones de la entrega original de los cambios en los tickets 13 a 23 y recoge las comprobaciones posteriores. El [ticket 24](issues/24-firma-en-iphone.md) documenta la firma en dispositivo.
