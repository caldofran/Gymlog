# 23 · Distinguir las marcas coincidentes en el historial

Status: resolved

Con tres sesiones de prensa de 82,5 kg en una misma fecha real, las marcas se tapan entre sí, el eje queda sin fecha y la leyenda muestra «Serie» además de «Ordinaria» y «Extra». La coincidencia también puede ocultar un lado en ejercicios por lado.

- Hacer visibles las marcas coincidentes sin alterar la fecha real ni la escala temporal.
- Mostrar la fecha cuando es la única del gráfico y reservar la leyenda de símbolos para los ejercicios por lado.
- Conservar el filtro y los registros textuales accesibles y mostrar el singular cuando se completó una serie.

## Comments

La prueba de interfaz reprodujo «1 completadas». Pasaron los seis casos de HistoryTests y HistoryUITests en iPhone 18 Pro con iOS 27.3. La prueba de interfaz reforzada registró prensa a 82,5 kg con 12, 10 y 9 repeticiones en una sesión ordinaria y dos extra. Pasó y su captura muestra tres marcas separadas, la fecha del 16 de noviembre de 2026 y únicamente «Extra» y «Ordinaria» en la leyenda. Swift Testing también comprobó las marcas de ambos lados con el mismo valor.
