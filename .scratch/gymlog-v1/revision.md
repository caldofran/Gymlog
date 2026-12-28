# Revisión de Gymlog v1

La revisión usa los once criterios de aceptación de la [especificación de producto](../../docs/requisitos-app-ios-seguimiento-fuerza.md#7-criterios-de-aceptación). Los doce tickets originales estaban cerrados. Al contrastar los flujos con la aplicación se abrieron once correcciones.

| Área | Funciones que ya estaban implementadas | Correcciones de esta revisión |
| --- | --- | --- |
| Hoy y registro · 01–04 | Tres días de fuerza con 34, 34 y 33 series. Sesión única, guardado local, recuperación de borradores y descanso. Series con carga, por lado, por tiempo y de calentamiento. | [13 · Corregir sin finalizar](issues/13-corregir-durante-sesion.md), [17 · Descanso y teclado](issues/17-descanso-teclado.md), [18 · Etiquetas al registrar](issues/18-etiquetas-registro.md), [20 · Unidades en pantallas estrechas](issues/20-etiquetas-de-campo-recortadas.md), [22 · Nota al finalizar](issues/22-nota-perdida-al-finalizar.md) |
| Calendario y descarga · 05 y 09 | Reserva y liberación de fechas, adelantos y retrasos, sesiones extra, ajustes por semana y volumen por fecha real. | [16 · Ejemplo de descarga](issues/16-ejemplo-descarga.md), [19 · Campos del editor](issues/19-etiquetas-objetivos.md) |
| Plan y borrador · 06 y 12 | Edición y versiones, historial por variante, borrador persistente y elección entre cargas en conflicto. | [14 · Combinar cambios compatibles](issues/14-objetivos-compatibles-borrador.md), [19 · Campos del editor](issues/19-etiquetas-objetivos.md) |
| Historial y progresión · 07, 08, 10 y 11 | Gráficos, referencias por aparición, corrección y eliminación de sesiones, doble progresión, confirmación de carga y aviso de caída de rendimiento. | [15 · Motivo de la última sugerencia](issues/15-motivo-sugerencia.md), [21 · Introducir la carga propuesta](issues/21-etiqueta-carga-propuesta.md), [23 · Marcas coincidentes en el gráfico](issues/23-puntos-historial-coincidentes.md) |

La v1 funciona sin cuenta y guarda los datos en el iPhone. La especificación deja para versiones futuras la exportación, las copias de seguridad, Apple Health y Apple Watch.

## Prueba manual en iPhone 17e con iOS 27.3

Se usó una instalación independiente con datos de prueba, la fecha local del simulador, almacenamiento persistente y notificaciones locales.

- Al abrir la app el lunes, Hoy mostró Fuerza 1, 80–95 minutos y 34 series. Tras actualizar la instalación con la sesión abierta se ofreció reanudarla.
- En Prensa se guardaron 82,5 kg, 12 repeticiones y RIR 0. Se pausó el descanso en 2:21, se copió la primera serie a la segunda y se corrigió la primera a 11 repeticiones. Tras cerrar y abrir la app, la primera tenía 11 y el borrador de la segunda conservaba 12. El descanso seguía en pausa en 2:21.
- Al guardar la segunda serie se inició un descanso de 150 segundos. Tras varios ajustes de 15 segundos, iOS mostró el aviso «Descanso terminado» al mismo tiempo que el panel de la app. Se descartó el aviso del panel y el resumen contabilizó dos series de trabajo.
- Hoy ofreció una sesión extra. Prensa mostró como referencia 82,5 kg y 12 repeticiones, el mejor resultado de la sesión ordinaria. Se completaron dos sesiones extra con una serie cada una, de 10 y 9 repeticiones. Las demás filas de Prensa quedaron omitidas.
- Se modificó la nota con el teclado y mediante accesibilidad. Se conservó al cancelar el cierre y, después de ampliarla y finalizar, se leyó completa en el resumen. Tras volver a abrir la app, Calendario mostró la nota, tres sesiones y cuatro series.
- Se marcó la semana como descarga y se comprobó que el ejemplo dejaba los campos vacíos. Al guardar dos series y RIR 4 para Prensa, Hoy pasó de 34 a 33 series y la nueva sesión mostró los objetivos ajustados.

## Alcance de las pruebas

Se usaron Xcode 27.3, el esquema Gymlog y los simuladores de iPhone 18 Pro y iPhone 17e con iOS 27.3. La compilación Release genérica para iOS se hizo sin firma.

- La ejecución completa en el 18 Pro hasta el ticket 21 pasó 84 pruebas, 103 al contar las parametrizaciones, sin omisiones ni avisos de ejecución. Los dos avisos de dimensiones de SwiftUI de la pasada anterior desaparecieron.
- Tras el ticket 22 se repitieron las pruebas afectadas. En el 18 Pro pasaron 70 pruebas de lógica, calendario, descanso y sesión. La última comprobación del editor en ese destino incluyó todas las pruebas de lógica y el cierre con nota, con 66 aprobadas. En el 17e también se comprobó la autocorrección al perder el foco.
- El ticket 23 corrigió una superposición detectada manualmente en el 17e. Pasaron seis pruebas de historial en el 18 Pro. Al dejar de responder la ventana de Simulator se revisó el resultado final en una captura de la prueba de interfaz ampliada. Mostró tres puntos distintos a 82,5 kg, la fecha y la leyenda «Extra» y «Ordinaria». El gráfico limita la separación del grupo a 72 puntos. Con muchas coincidencias las marcas pueden solaparse parcialmente. Cada resultado se puede consultar por separado en Registros.
- Con los cambios de los tickets 22 y 23 integrados, en el 17e pasaron las 67 pruebas de lógica y las dos pruebas de interfaz seleccionadas para cierre con nota y descarga con historial y volumen. Fueron 69 pruebas, 88 ejecuciones con las parametrizaciones, sin omisiones ni avisos de ejecución.

- La suite completa del 18 Pro pasó con los tickets 22 y 23 integrados. Se repitió después del [cambio de firma](issues/24-firma-en-iphone.md). En cada pasada se superaron las 67 pruebas de lógica y las 21 de interfaz, 107 ejecuciones contando los casos parametrizados, sin fallos, omisiones ni avisos de ejecución.
- Se validó la firma de desarrollo de la compilación Debug para iPhone. Una copia sin configuración local también compiló en Release para iOS genérico sin firma.

Las ejecuciones parciales se solapan. Las [instrucciones de reproducción](../../README.md) incluyen los recorridos manuales. En un iPhone físico quedan por comprobar el modo avión, las notificaciones y el recorrido con VoiceOver, incluida la lectura del título y el campo del peso propuesto.
