# 17 · Evitar que el descanso tape los campos de registro

Status: resolved

En iPhone 18 Pro con iOS 27.3, al registrar la carga de la segunda serie, el panel de descanso tapaba el campo de repeticiones. Falló DeloadUITests al intentar introducir 12 repeticiones.

- Permitir completar los valores consecutivos con el teclado abierto sin interrumpir el descanso ni perder la posibilidad de consultar y controlar el temporizador al terminar de escribir.

## Comments

El panel deja espacio mientras se escribe. Al ocultar el teclado se recuperan los controles y la cuenta sigue usando el vencimiento anterior. El recorrido de descarga que fallaba con la segunda serie pasó en iPhone 18 Pro con iOS 27.3. RestTimerUITests también pasó en iPhone 17e.
