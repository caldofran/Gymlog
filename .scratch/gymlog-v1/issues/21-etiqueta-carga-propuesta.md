# 21 · Identificar el siguiente peso disponible al editarlo

Status: resolved

Al escribir una carga manual para confirmar la sugerencia, desaparece la etiqueta «Siguiente peso disponible (kg)». PlanDraftUITests registra el aviso de SwiftUI «Invalid frame dimension (negative or non-finite)» al enfocar ese campo en iOS 27.3.

- Mantener visible y accesible la etiqueta con el valor escrito.
- Colocar «Ocultar teclado» en la barra superior del mismo modo que en el registro, y comprobar que ocultarlo conserva la carga introducida.

## Comments

La ejecución integrada anterior reprodujo el aviso al enfocar `progression-next-load` en PlanDraftUITests y ProgressionUITests. La etiqueta aparece encima del valor y el botón se traslada a la barra superior. ProgressionUITests comprueba el nombre accesible, la etiqueta visible con el valor escrito, la ubicación del botón y la carga que se confirma. Los dos recorridos pasaron sin el aviso en iPhone 18 Pro con iOS 27.3. La revisión independiente señaló que conviene comprobar en un iPhone con VoiceOver la lectura del título y el campo en dos paradas consecutivas.
