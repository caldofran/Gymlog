# Gymlog

App de iPhone para consultar y registrar entrenamientos de fuerza en español. La rutina se activa en la primera apertura y se guarda en el dispositivo.

## Compilar y ejecutar

Abre `Gymlog.xcodeproj` con Xcode. La base del proyecto es Xcode 27.2, SDK de iOS 27.2 y Swift 6.4.2 en modo Swift 6. También se ha compilado con Xcode 27.3. La app exige iOS 27.0 o posterior. Selecciona el esquema compartido **Gymlog**, elige un iPhone en Simulator y pulsa **Run**. Instala el runtime de simulación desde los ajustes de Xcode si aún no está disponible.

Para consultar los destinos y ejecutar las pruebas desde terminal:

```sh
rtk xcodebuild -project Gymlog.xcodeproj -scheme Gymlog -showdestinations
rtk xcodebuild test -project Gymlog.xcodeproj -scheme Gymlog -destination 'platform=iOS Simulator,id=UDID' -parallel-testing-enabled NO
```

### Firma en un iPhone

Simulator funciona sin cuenta de desarrollador. Para ejecutar la app en un iPhone, añade tu cuenta en Xcode y crea `Local.xcconfig` junto a `Signing.xcconfig` con la línea `DEVELOPMENT_TEAM = TU_ID_DE_EQUIPO`. Sustituye el valor por el identificador de tu equipo. Git ignora este archivo. Xcode gestiona automáticamente el perfil de desarrollo.

Si usas otro equipo, elige un identificador de app único en **Signing & Capabilities** y actualiza los identificadores de los dos targets de pruebas con los sufijos `.tests` y `.uitests`. Al cambiar el identificador, iOS instala otra app con almacenamiento independiente.

## Comprobar Hoy

- Abre la app en una instalación limpia. Hoy debe mostrar Fuerza 1 el lunes, Fuerza 2 el miércoles o Fuerza 3 el viernes, con duración, ejercicios y 34, 34 o 33 series respectivamente. Los demás días muestra **Sin entrenamiento programado**.
- Las pruebas de interfaz fijan la fecha y comprueban Hoy tanto un lunes como un día de descanso. La prueba de persistencia verifica que se mantiene la fecha inicial de activación.
- En un iPhone físico, abre la app en modo avión y comprueba que se conserva el plan. Usa VoiceOver y el mayor tamaño de texto de accesibilidad para recorrer Hoy y comprobar que puedes llegar desde el resumen hasta el último ejercicio y oír sus series, objetivo y unidad.

## Verificar los flujos en Simulator

- **Registro y reanudación.** Inicia Fuerza 1, registra una serie de prensa con 82,5 kg, 12 repeticiones y RIR 0. Deja otra fila a medias, cierra la app y reábrela. Comprueba la serie, el borrador y el descanso. Repite en modo avión con un iPhone físico. Finaliza y verifica las omisiones. En otro entrenamiento prueba una búlgara de 12/10, una plancha de 40 s y una serie de calentamiento.
- **Corrección durante el entrenamiento.** Pausa el descanso y pulsa **Corregir serie**. Cambia las repeticiones, guarda y comprueba que el descanso sigue en pausa. Copia la serie a la siguiente fila y verifica la convención de carga, las repeticiones y el RIR antes de guardar. En la búlgara, guarda solo la izquierda, escribe los datos de la derecha y corrige la izquierda. Comprueba que la derecha conserva el borrador y que el descanso empieza al guardar el segundo lado.
- **Nota al finalizar.** Escribe una nota y pulsa **Finalizar sesión** con el teclado abierto. Confirma la omisión de las series pendientes y comprueba la nota en el resumen y en el calendario tras reabrir la app.
- **Calendario.** Desde el domingo, elige Fuerza 1 para el lunes siguiente. Comprueba que el lunes queda cubierto y que el volumen se atribuye al domingo. Repite el día previsto ya cubierto y localiza la sesión extra en calendario e historial.
- **Gráfico.** Registra el mismo peso en Prensa en una sesión ordinaria y dos extra el mismo día. En Historial → Prensa, comprueba que las tres marcas se distinguen, que aparece la fecha y que cada registro conserva sus repeticiones.
- **Corrección.** Finaliza una sesión sin series de trabajo completas y vuelve a iniciar su fecha prevista. Desde el historial, corrige una serie de la primera sesión. Comprueba que la corrección aparece en el historial y el volumen, mientras la segunda conserva la fecha prevista. Si descartas o eliminas la segunda sesión, la fecha vuelve a estar disponible.
- **Descarga.** Marca una semana en Calendario. Ajusta la prensa a dos series y RIR 4. Comprueba la prescripción al iniciar, la etiqueta y el volumen al finalizar. Revisa de nuevo la prensa la semana siguiente para comprobar que vuelve a tres series y conserva la referencia ordinaria.
- **Progresión.** Con un objetivo de 3×8–12, RIR 2 e incremento de 2,5 kg, registra tres series de 12 a 80 kg con RIR 2. Confirma la propuesta de 82,5 kg y abre Historial → Prensa. Comprueba que se explica la subida y que no puedes volver a confirmarla. Corrige una serie a 11 repeticiones y comprueba el aviso y la carga confirmada. En la plancha, abre la revisión del bloque y comprueba el registro de segundos.
- **Borrador.** Guarda un borrador con una carga sugerida distinta. En el plan activo, confirma una propuesta de carga y edita el descanso. Activa el borrador, elige qué carga conservar y comprueba que se incorpora el descanso del plan activo.
- **Cambios compatibles.** Con la rutina inicial, crea otra variante de prensa en el borrador con la misma modalidad. En el plan activo, cambia solo el rango a 9–12 repeticiones. Revisa y activa el borrador. Deben conservarse la nueva variante y el rango de 9–12 sin pedir que elijas entre ellos.
- **Unidades y teclado.** En un iPhone 17e, comprueba que «Carga de máquina (kg)» se lee completa al registrar y corregir una serie. Con el tamaño de texto de accesibilidad máximo, comprueba que el valor aparece debajo de la etiqueta. Para una propuesta sin incremento configurado, escribe 82,5 en «Siguiente peso disponible (kg)» y oculta el teclado desde la barra superior. Deben seguir visibles el nombre del campo y el valor introducido.
