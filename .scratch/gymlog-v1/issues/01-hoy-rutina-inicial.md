# 01: Abrir Hoy con la rutina inicial

**Status:** resolved

**Qué construir**

Abrir Gymlog en un iPhone y ver qué entrenamiento toca hoy, con la rutina inicial disponible desde la primera apertura sin conexión.

**Blocked by:** Ninguno. Puede empezar de inmediato.

- [x] El proyecto nativo de Xcode usa la configuración JSON, SwiftUI, SwiftData local, modo de lenguaje Swift 6 y mínimo iOS 27.0. Se compila con Xcode, Swift y el SDK estables vigentes según la especificación.
- [x] Una instalación limpia crea una sola rutina activa, con Fuerza 1, 2 y 3 los lunes, miércoles y viernes. Los ejercicios, el orden, los objetivos y las duraciones corresponden a la rutina acordada.
- [x] Las sesiones previstas tienen 34, 34 y 33 series de trabajo, con tres series de press militar cada día. El historial y las cargas iniciales están vacíos.
- [x] Hoy muestra el entrenamiento de la fecha local, su duración, los ejercicios y las series. En un día sin entrenamiento programado, la pantalla indica ese estado.
- [ ] En Simulator, la app abre en español y funciona sin cuenta y sin conexión. Reabrirla conserva la rutina activa y su fecha inicial de activación. Las instrucciones permiten compilar y ejecutar la app con el esquema compartido.
- [ ] Los contenidos de Hoy se pueden recorrer con VoiceOver y leer con tamaños de texto grandes.

## Comments

Integrado en `codex/gymlog-v1` con `5f2f90b` y consolidado en `9de5680`. OpeningTodayTests y TodayUITests verifican la instalación, la rutina inicial, la reapertura y el tamaño de texto máximo.

Quedan por comprobar el modo avión y VoiceOver con un iPhone físico.
