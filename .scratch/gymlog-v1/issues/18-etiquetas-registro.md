# 18 · Identificar los valores al registrar y corregir series

Status: resolved

Al copiar una serie, el usuario solo ve números en los campos. La convención de carga, repeticiones, segundos y RIR se deben reconocer también cuando los controles tienen valores. Verificarlo en el registro y la corrección.

## Comments

SessionUITests y SeriesModalitiesUITests verifican que las etiquetas se mantienen al copiar y corregir, indican lado y serie, y que el control del teclado no se superpone al valor. La prueba por lado confirmó 12,5 kg después de reabrir. También pasó la corrección y eliminación en el historial del iPhone 17e con iOS 27.3.
