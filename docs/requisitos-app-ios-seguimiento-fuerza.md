# Requisitos de producto de Gymlog

## 1. Objetivo y alcance

Gymlog es una app para iPhone que permite registrar entrenamientos de fuerza, consultar cómo evoluciona cada ejercicio y decidir ajustes de carga o volumen con el historial a la vista. La primera versión es de uso personal, en español y en kilogramos. Todos los flujos funcionan sin conexión y sin cuenta. Los datos se guardan en el dispositivo.

En el primer inicio se activa la rutina de la sección 8 con el historial vacío. El flujo principal es abrir Hoy, iniciar la sesión, registrar las series, finalizar, consultar el progreso y, cuando corresponda, confirmar una nueva carga. La exportación, las copias de seguridad, Apple Health y Apple Watch quedan para futuras versiones.

## 2. Hoy y calendario

- Hoy muestra el entrenamiento previsto para la fecha local, con ejercicios, series de trabajo y duración estimada. Si hay una sesión en curso, la acción principal es **Reanudar sesión**. Solo puede haber una sesión en curso.
- La vista semanal muestra los entrenamientos programados, enlaza a los registros finalizados e indica las semanas de **Descarga**. Una fecha prevista pasada sin una sesión completada aparece como **Sin registro**.
- Al iniciar otro día del plan, la app propone la fecha prevista de ese día en la semana en curso. El usuario puede elegir otra fecha prevista pendiente del mismo día del plan, incluso de otra semana. La sesión guarda la fecha prevista seleccionada y la fecha local real de inicio. Si se entrena en otra fecha, la fecha prevista muestra cuándo se realizó y el registro aparece en el día real. La fecha real determina la semana a la que se atribuye el volumen y si se aplica la descarga.
- Se puede repetir un día cuya fecha prevista ya está cubierta. Esa sesión se guarda como **Extra**, sin cubrir otra fecha. Sus series aparecen en el historial, el gráfico y el volumen semanal. Las reglas de progresión y la carga de referencia se basan en sesiones programadas y ordinarias.
- La fecha prevista se reserva al iniciar una sesión y se da por cubierta al finalizar con al menos una serie de trabajo completa. Descartar la sesión, eliminarla o dejarla sin series de trabajo completas tras una corrección libera esa fecha. Finalizar sin ninguna serie de trabajo completa conserva el registro disponible como finalizado incompleto y deja la fecha libre. El resumen semanal cuenta como completadas las sesiones con alguna serie de trabajo completa.
- Cada versión rige las fechas previstas desde su activación. Si cambias el martes un entrenamiento de lunes a jueves, el lunes pasado conserva su programación y el jueves aparece con la versión nueva. Si adelantas el lunes al domingo y después cambias ese día del plan al martes, se conserva el lunes ya cubierto y el nuevo horario rige desde la semana siguiente. Las fechas vinculadas a sesiones en curso conservan su asignación.
- Una sesión nueva siempre usa la prescripción activa al iniciarse. Se puede cubrir una fecha de una versión anterior si ese día del plan sigue existiendo en la vigente. Si el día se ha eliminado, su fecha pasada se conserva en el calendario como **Sin registro** cuando corresponda y queda sin opción de iniciar una sesión para cubrirla.

## 3. Registrar y corregir una sesión

### Registro

- Mostrar los ejercicios en el orden del plan, con las series previstas, repeticiones o segundos, objetivo de RIR cuando corresponda y último registro comparable. Al iniciar, guardar la versión, la marca de descarga y la prescripción efectiva. Durante la sesión se pueden cambiar los valores ejecutados, añadir series y marcar omisiones. Las variantes se eligen en el plan y se mantienen fijas durante la sesión.
- Mostrar una fila por serie de trabajo prevista. Guardar explícitamente cada serie. Copiar la serie anterior o recuperar la carga de la última sesión comparable rellena campos editables y deja la fila por guardar. Permitir marcar como omitida una serie o todas las pendientes de un ejercicio.
- Las series adicionales de trabajo completas cuentan para el volumen y aparecen en el historial y el gráfico. Las series de calentamiento se etiquetan y aparecen en el registro. Las métricas de trabajo y la progresión usan solo series de trabajo.
- Aceptar coma o punto para la carga en kg y valores mayores o iguales a cero. Un campo vacío representa un dato pendiente. Las repeticiones y los segundos completados son enteros positivos. El RIR real es opcional y se registra como entero no negativo. Un RIR de 0 indica que quedaban cero repeticiones en reserva.
- Guardar el estado durante el entrenamiento, incluidos los campos pendientes y los lados registrados. Tras cerrar y reabrir la app se recuperan la sesión, los ejercicios, las series, los borradores y el temporizador.
- Lanzar el temporizador de descanso al completar una serie de trabajo. En una serie por lado, se inicia al completar el segundo lado. Se puede ajustar, pausar, reanudar o descartar. Mientras corre, el tiempo restante se calcula a partir de la hora de fin. Usar una notificación local cuando el usuario haya concedido permiso.
- Al finalizar, pedir confirmación si quedan series pendientes. Las filas pendientes sin datos de ejecución guardados pasan a **Omitida**. Si hay ejecución parcial, conservarla como **Incompleta** en el historial. Guardar inicio, fin y nota opcional. Se puede descartar una sesión en curso. Si contiene series guardadas, pedir confirmación.

### Modalidades

| Modalidad | Datos obligatorios de una serie completa | Convención |
|---|---|---|
| Con carga, bilateral o simultánea | Kilogramos y repeticiones | Mostrar qué representan los kilos junto al campo, por ejemplo peso total, carga de máquina o peso por mancuerna. |
| Por lado | Repeticiones en ambos lados y kilogramos por lado si el ejercicio tiene carga | Guardar cada lado y permitir copiar sus datos al otro. Una fila con los dos lados completos cuenta como una serie. Un único RIR de la fila representa el lado más exigido. |
| Peso corporal | Repeticiones o segundos según la variante | Se puede guardar sin kilos cuando se hace sin carga externa. |
| Isométrico por tiempo | Segundos | La plancha empieza con un objetivo de 30–45 s. |

La convención de carga se precarga cuando el equipo es explícito. Para variantes con equipo ambiguo, como press militar o elevaciones laterales, se pide la convención antes del primer registro con carga y se reutiliza en las demás apariciones de esa variante. Tras registrar una variante, un cambio de máquina o de convención se representa en el plan mediante otra variante. El historial muestra siempre la convención que se usó en cada registro. Si se muestra una suma de los lados, se etiqueta como tal.

### Correcciones

Se pueden corregir los valores de las series, completar o cambiar omisiones y editar la nota de una sesión finalizada. Las fechas, la variante y la prescripción guardadas al iniciar se conservan. Las correcciones y eliminaciones actualizan el calendario, los gráficos, los totales, las sugerencias y los avisos afectados. Eliminar un entrenamiento requiere confirmación.

## 4. Historial y carga de referencia

- La lista de ejercicios muestra fecha del último registro y carga reciente. El detalle contiene gráfico por fecha real, historial, series previstas y completadas por sesión, y última sugerencia con su motivo. Los puntos del gráfico se ofrecen también en texto para VoiceOver. El resumen semanal muestra sesiones de fuerza completadas, series de trabajo completas y notas.
- Para una variante con carga, el gráfico usa la serie de trabajo completa de mayor carga y muestra sus repeticiones. En caso de empate, usa la de más repeticiones. Para una variante sin carga, muestra la mejor serie completa en repeticiones o segundos. En ejercicios por lado, mostrar un punto por lado con su propia mejor serie dentro de las filas completas e identificar si un lado queda por debajo del objetivo de progresión en las series previstas. Mostrar también las sesiones extra y de descarga con su etiqueta.
- El gráfico agrupa por variante y permite filtrar por día del plan. Por ejemplo, el press de pecho del lunes con dos series y el del miércoles con cuatro comparten gráfico, pero cada aparición tiene su propio registro comparable y su propia progresión.
- El último registro comparable en la pantalla de sesión es el más reciente por inicio real que contiene una serie de trabajo completa de esa aparición y variante en una sesión finalizada, programada y ordinaria. Una edición de objetivos puede conservar el registro como referencia. La señal de caída aplica los requisitos más estrictos de la sección 5.
- Si hay una carga sugerida fijada en el plan, se muestra como objetivo y se presenta aparte la carga realizada en el último registro comparable. El usuario puede cambiar los valores que vaya a registrar durante la sesión. Solo una edición explícita del plan o la confirmación de una sugerencia cambia la carga para sesiones futuras.
- Si todavía no hay una carga fijada, usar como propuesta la mayor carga de las series completas del último registro comparable. Si esa sesión contiene cargas distintas por lado, mostrar los registros de los dos lados y dejar la propuesta sin rellenar. La primera sesión de una aparición y variante empieza con la carga en blanco si el plan aún carece de una carga fijada.

## 5. Progresión y descarga

### Doble progresión

Aplicar a ejercicios con carga y rango de repeticiones. Evaluar al finalizar una sesión programada y ordinaria, con la prescripción efectiva guardada. Usar las filas de trabajo previstas. Para ejercicios por lado, comprobar los dos lados. Las series adicionales y de calentamiento quedan fuera de la evaluación.

1. Mostrar **Datos insuficientes para sugerir una subida** si falta RIR real u objetivo, queda alguna serie prevista omitida o incompleta, se mezclan cargas entre series o se usaron cargas distintas por lado.
2. Con datos suficientes, mostrar **Subir carga** si todas las series previstas alcanzaron al menos el tope de repeticiones y su RIR real alcanza el mínimo objetivo. Ambos lados deben alcanzar el tope en una serie por lado. Un RIR real por encima del objetivo también permite la subida.
3. Mostrar el motivo con recuento de series, repeticiones, carga y RIR. Si la variante tiene un incremento configurado, usarlo para calcular la propuesta. Por ejemplo, 3 de 3 series de prensa al tope de 12 repeticiones con 80 kg y RIR 2 permiten proponer 82,5 kg con un paso de 2,5 kg. Sin incremento configurado, pedir la siguiente carga disponible.
4. Con datos suficientes y si falta el tope o el mínimo de RIR, mostrar **Mantener y acumular repeticiones**. Para ejercicios sin carga o por tiempo, mostrar la evolución de repeticiones o segundos.

La sugerencia pendiente se puede revisar, confirmar o descartar. Al completar otra sesión comparable o corregir el registro que sustenta la propuesta, actualizar el resultado y retirar las propuestas que hayan quedado obsoletas. Si cambian la variante o los objetivos de series, repeticiones o RIR, la propuesta anterior caduca y la siguiente sesión con la nueva prescripción puede generar otra. La confirmación fija la carga para sesiones ordinarias nuevas de esa aparición y variante. Las otras apariciones mantienen sus cargas. Si una corrección o eliminación invalida la sugerencia que motivó la carga vigente, la carga confirmada se mantiene y la app muestra un aviso para revisarla.

### Señal de revisión

- Para una aparición, recorrer sus sesiones programadas y ordinarias en orden de inicio real. Se requieren tres sesiones consecutivas con la misma variante, carga, cantidad de series previstas, rango de repeticiones y objetivo de RIR. Todas las series previstas deben estar completas y tener RIR real dentro del objetivo. Una sesión ordinaria intermedia programada para esa aparición que resulte incompleta o incompatible corta la secuencia. Se omiten las sesiones extra y de descarga.
- Sumar las repeticiones de las series previstas de cada sesión. Para un ejercicio por lado, contar en cada serie las repeticiones del lado que hizo menos. Mostrar **Revisar recuperación o carga** cuando el total baje en las dos comparaciones. El aviso incluye las tres fechas, los totales y acceso a esas sesiones y a los ajustes manuales de descanso, carga o series.
- Cuando coincidan ambas señales, dar prioridad a **Revisar recuperación o carga** y dejar disponible el ajuste manual. Mostrar también una opción de revisar el bloque a las 4–6 semanas con el historial acumulado. Los cambios del plan requieren una acción del usuario.

### Descarga manual

- En la vista semanal se puede marcar o desmarcar como descarga la semana en curso o una futura. La marca cubre de lunes a domingo en fecha local. Mostrar **Descarga** en Hoy y en el calendario durante esa semana.
- Permitir ajustar temporalmente series, carga sugerida y RIR objetivo por aparición. Cada ajuste es opcional. Como ejemplo, mostrar una reducción de 3 a 2 series o de 2 a 1, con objetivo de RIR 3–4. El inicio de una sesión usa la descarga de su fecha real y guarda la marca y los objetivos efectivos. La modificación de una descarga se aplica a sesiones nuevas.
- Las series realizadas durante la descarga cuentan en el resumen semanal y aparecen etiquetadas en el gráfico e historial. Las sesiones de descarga quedan fuera de la doble progresión, la carga de referencia y la señal de caída. La semana siguiente recupera los objetivos ordinarios y las referencias ordinarias anteriores.

## 6. Plan, datos y accesibilidad

- Mantener una rutina activa. El editor permite cambiar el día semanal, añadir, eliminar y ordenar ejercicios, y editar variante, series, repeticiones o segundos, RIR, descanso y carga sugerida. Un cambio guardado en el plan activo crea una versión para sesiones nuevas. Las sesiones en curso y finalizadas conservan sus datos de inicio.
- Una aparición tiene una identidad estable al reordenarla, editar sus objetivos o asignarle otra variante. La carga y el historial comparable se vinculan a la combinación de aparición y variante. Al asignar otra variante, se usa su propia carga e historial. Si se recupera una variante anterior, se recuperan sus referencias para esa aparición.
- Se puede guardar un borrador persistente a partir de la rutina activa y activarlo más adelante. Al activarlo, comparar el borrador y la rutina vigente con la versión de origen. Incorporar los cambios compatibles, como un descanso editado solo en la rutina activa. Si ambos cambiaron el mismo dato de forma incompatible, pedir cuál conservar antes de activar. Mostrar también la carga vigente y la del borrador para cada aparición cuya carga se confirmó en el plan activo después de guardar el borrador y que difiera al activarlo. Pedir una elección explícita en esos casos.
- Admitir tamaños de texto del sistema y VoiceOver. Etiquetar unidades y lados, usar controles de tamaño cómodo y teclados apropiados, y mantener accesible la acción de guardar.

### Plataforma y herramientas

- **Compatibilidad.** Mínimo iOS 27.0. Validar la app en la versión pública estable más reciente de iOS. A 16 de noviembre de 2026 es iOS 27.2.1. Comprobar la disponibilidad antes de usar una API introducida después del mínimo. [Versiones públicas de Apple](https://support.apple.com/en-us/100100)
- **Herramientas.** Usar Xcode y su compilador Swift en sus versiones estables vigentes. La base verificada es Xcode 27.2, SDK de iOS 27.2 y compilador Swift 6.4.2 en modo de lenguaje Swift 6. Crear el proyecto nativo de Xcode con su configuración JSON y usar Simulator para los flujos de aceptación y `xcodebuild` para compilación y pruebas reproducibles. [Versiones compatibles de Xcode](https://developer.apple.com/xcode/system-requirements/), [Swift 6.4.2](https://forums.swift.org/t/announcing-swift-6-4-2/90337), [formato de proyecto de Xcode](https://developer.apple.com/documentation/xcode/updating-your-xcode-project-configuration-file-format)
- **Frameworks.** Usar SwiftUI para la interfaz, SwiftData con almacenamiento local para la persistencia, Swift Charts para el progreso y UserNotifications para los avisos de descanso. Usar Swift Concurrency para el trabajo asíncrono. [SwiftUI](https://developer.apple.com/documentation/swiftui), [SwiftData](https://developer.apple.com/documentation/swiftdata), [Swift Charts](https://developer.apple.com/documentation/charts), [UserNotifications](https://developer.apple.com/documentation/usernotifications)
- **Pruebas.** Usar Swift Testing para las reglas de progresión y las pruebas de integración de persistencia. Usar XCTest y XCUIAutomation para las pruebas automatizadas de interfaz. [Pruebas en Xcode](https://developer.apple.com/documentation/xcode/testing)

### Datos mínimos

| Concepto | Datos mínimos |
|---|---|
| Variante | ID estable, nombre, modalidad, unidad, convención de carga e incremento opcional. |
| Versión del plan | ID, activación, agenda semanal, días y apariciones ordenadas con sus objetivos. |
| Día del plan | ID estable, nombre y día de la semana en cada versión. |
| Aparición | ID estable, día del plan, variante, objetivos, descanso y carga sugerida. |
| Borrador de rutina | Versión de origen y cambios editables pendientes de activar. |
| Semana de descarga | Fecha local del lunes, marca y ajustes opcionales por aparición. |
| Sesión | ID, fecha real, fecha prevista si corresponde, inicio, fin, estado, día del plan, versión, prescripción efectiva, marca de descarga y nota. |
| Serie | Sesión, aparición, orden, tipo de trabajo o calentamiento, condición de prevista o añadida, estado, carga y unidad, repeticiones o segundos, valores por lado y RIR opcional. |
| Carga confirmada desde una sugerencia | Aparición, variante, carga y referencia al registro que motivó la decisión. |

## 7. Criterios de aceptación

1. **Instalación limpia.** Hay tres días de fuerza con 34, 34 y 33 series de trabajo, 101 en total. El press militar tiene tres series cada día. Hoy muestra el entrenamiento correspondiente cuando hay uno programado. El historial y las cargas iniciales están vacíos.
2. **Reanudación sin red.** Iniciar Fuerza 1, guardar una serie de prensa con 82,5 kg y RIR 0, cerrar la app y reabrirla en modo avión. Se recupera una sola sesión activa con ambos valores, los borradores y el descanso restante. Finalizar con una fila pendiente distingue las series completas de las omitidas.
3. **Por lado, por tiempo y calentamiento.** Una búlgara de 12 repeticiones a la izquierda y 10 a la derecha cuenta una serie completa y el lado derecho condiciona la subida. Si se finaliza con solo el lado izquierdo registrado, el dato se conserva y esa fila no suma volumen. Una plancha de 40 s se guarda sin kilos. Una serie de aproximación aparece en el historial y queda fuera de los totales.
4. **Doble progresión.** Para 3×8–12 con RIR 2 y paso de 2,5 kg, 12/12/12 a 80 kg con RIR 2 propone 82,5 kg. Con 12/12/11 o un RIR por debajo de 2 se sugiere mantener. Un RIR vacío, una fila prevista omitida o cargas diferentes en las filas previstas dejan datos insuficientes. Para RIR 1–2, completar al tope con RIR 3 permite proponer una subida. Con cargas distintas a izquierda y derecha se muestran ambas y la decisión de subir es manual.
5. **Versiones y variantes.** Finalizar una sesión y cambiar en el plan el número de series, el orden o la máquina. El historial conserva la prescripción original. La otra máquina tiene su propio historial y carga. Al restaurar la variante anterior, se recupera su referencia. Los registros del lunes y miércoles pueden compartir gráfico y mantener cargas independientes.
6. **Corrección y sugerencias.** Confirmar 82,5 kg y corregir después la serie que motivó la subida. Se recalculan el gráfico, los totales y las sugerencias, la carga vigente se mantiene y aparece un aviso. Si se cambia el objetivo antes de confirmar, se retira cualquier propuesta que haya quedado obsoleta. Si una sesión se corrige hasta quedar sin series de trabajo completas, conserva sus datos y libera la fecha prevista.
7. **Señal de revisión.** Tres sesiones de rumano comparables con 24, 23 y 22 repeticiones muestran aviso con fechas y totales. Una sesión ordinaria intermedia con una omisión, otra variante o un objetivo de RIR distinto corta la secuencia. Intercalar una sesión extra o de descarga permite comparar las tres ordinarias originales. Si también se cumple la regla de subida, se prioriza el aviso.
8. **Descarga.** Ajustar la prensa de 3 a 2 series con RIR 4 en una semana marcada. El historial y el gráfico muestran la descarga y el total semanal incluye las dos series. La sesión no genera una subida ni afecta al aviso de caída. La siguiente semana vuelve a tres series y a la referencia ordinaria previa. Una sesión adelantada fuera de la semana de descarga usa la prescripción de su fecha real.
9. **Calendario y sesiones extra.** Hacer el domingo el entrenamiento del lunes siguiente. El lunes figura como cubierto y el volumen pertenece a la semana del domingo. Si se repite ese día del plan dentro de la semana ya cubierta, la segunda sesión figura como extra y queda fuera de las reglas de progresión. Al mover el lunes al martes después de adelantarlo, se conserva la fecha cubierta y el martes rige desde la semana siguiente.
10. **Sesión descartada o parcial.** Descartar una sesión después de confirmar el descarte de una serie guardada permite volver a iniciar la fecha prevista. Finalizarla con ejecución parcial pero sin una serie de trabajo completa conserva el historial parcial y deja la fecha libre.
11. **Borrador.** Guardar un borrador, confirmar después una carga en la rutina activa y cambiar por separado el descanso. Al activar el borrador, el descanso compatible se incorpora y la app pide resolver cualquier diferencia entre la carga confirmada y la del borrador.

La entrega de implementación incluye una app ejecutable en simulador con el plan precargado, pruebas de progresión y persistencia, e instrucciones breves para compilar y probar los flujos anteriores.

## 8. Rutina inicial

### Semana recurrente

| Día | Actividad | Duración estimada |
|---|---|---|
| Lunes | Fuerza 1 | 80–95 min |
| Miércoles | Fuerza 2 | 85–100 min |
| Viernes | Fuerza 3 | 85–100 min |

### Días de fuerza

El orden de cada columna es el orden inicial del entrenamiento. El signo × separa series de trabajo y repeticiones o segundos. Cuando se indica «por lado» o «por pierna», el objetivo se aplica a cada lado y la fila completa cuenta como una serie.

| Bloque | Día 1 · lunes | Día 2 · miércoles | Día 3 · viernes |
|---|---|---|---|
| Pierna | Prensa 3×8–12<br>Extensión de cuádriceps 2×12–15<br>Aductores en máquina 2×12–15 | Peso muerto rumano 3×8–10<br>Curl femoral 2×10–15<br>Prensa con pies altos 2×10–12 | Zancada búlgara 2×8–12 por pierna<br>Extensión de cuádriceps 2×12–15<br>Curl femoral 2×10–15 |
| Pecho | Press inclinado con mancuernas 2×8–12<br>Press de pecho en máquina 2×8–12 | Press de pecho en máquina 4×8–12 | Press de pecho en máquina 3×8–12<br>Press inclinado con mancuernas 2×8–12 |
| Espalda | Remo en polea 3×8–12<br>Jalón neutro 2×10–12 | Remo con agarre cerrado 3×8–12<br>Jalón 2×10–12 | Remo en T 3×8–12<br>Remo en máquina 2×8–12 |
| Hombro | Press militar 3×8–12<br>Elevaciones laterales 3×12–20 | Press militar 3×8–12<br>Elevaciones laterales 3×12–20 | Press militar 3×8–12<br>Elevaciones laterales 2×12–20 |
| Brazos | Bloque común | Bloque común | Bloque común |
| Abdomen y gemelos | Crunch 2×12–15<br>Plancha 2×30–45 s | Crunch en polea 2×12–15<br>Pallof 2×10–12 por lado | Dead bug 2×8–12 por lado<br>Gemelos 2×12–20 |
| Series de trabajo | **34** | **34** | **33** |

**Bloque común de brazos.** Curl Bayesian 2×10–15, curl predicador 2×10–15, extensión de tríceps con cuerda 2×10–15 y extensión unilateral de tríceps 2×10–15 por lado.

**Valores de ejecución.** Sugerir de 10 a 15 min de calentamiento y aproximación. Preseleccionar 150 s de descanso para compuestos y 90 s para accesorios, ambos editables por ejercicio. Inicialmente son compuestos la prensa, el rumano, la búlgara, los presses, los remos y los jalones. El objetivo inicial es RIR 2 en compuestos y RIR 1–2 en aislamientos. Los ejercicios de abdomen se pueden registrar con RIR opcional sin objetivo precargado.

**Primeros 14 días.** El rumano y la búlgara tienen objetivo inicial de RIR 3 durante los primeros 14 días naturales desde la activación inicial de la rutina. Desde el día 15 pasan a RIR 2. El usuario puede editar los objetivos. Al iniciar cada sesión se guarda el objetivo efectivo.

## Documentos relacionados

- [Glosario de Gymlog](../GLOSSARY.md)
- [Decisión sobre la fecha prevista, la fecha real y las sesiones extra](adr/0001-fecha-prevista-y-fecha-real.md)
- [Decisión sobre la identidad de las apariciones y las variantes](adr/0002-identidad-de-la-aparicion-y-la-variante.md)
