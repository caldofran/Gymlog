# 20 · Evitar el recorte de las etiquetas de campo

Status: resolved

En iPhone 17e con iOS 27.3 y el tamaño de texto habitual, «Carga de máquina (kg)» queda cortada al pasar a dos líneas en las series de prensa.

- La convención de carga cabe en una línea en el ancho y tamaño de texto habituales del iPhone 17e.
- Las etiquetas largas se pueden leer completas si necesitan varias líneas. Revisar también la corrección de series y los objetivos del plan y de descarga.
- Los campos conservan sus unidades, etiquetas accesibles, edición y foco al cambiar de campo.
- Verificar la regresión y los recorridos afectados en Simulator.

## Comments

La prueba inicial reprodujo el recorte en iPhone 17e con iOS 27.3. La etiqueta disponía de 142,67 pt y el texto requería 173,05 pt. Los campos numéricos de registro, corrección, plan y descarga dan prioridad a la etiqueta y colocan el valor debajo del título en los tamaños de accesibilidad.

Pasaron siete pruebas de interfaz en iPhone 17e con iOS 27.3. Se comprobó el ancho de las etiquetas en las dos primeras series de prensa y en corrección, la separación entre campos con el tamaño máximo de texto, las etiquetas por lado, el enfoque y la edición en plan y descarga.
