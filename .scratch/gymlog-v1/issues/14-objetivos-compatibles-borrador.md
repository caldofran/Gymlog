# 14 · Conservar objetivos compatibles al activar un borrador

Status: resolved

La sección 6 pide incorporar cambios compatibles. Si el borrador cambia de máquina y el plan activo modifica el rango de repeticiones, se perdía uno de los dos al elegir.

- Combinar cambios compatibles de variante y rango en ambos sentidos.
- Mantener la elección explícita para cargas incompatibles y objetivos con unidades distintas.

## Comments

PlanDraftTests comprueba ambas direcciones de combinación y cada elección para cargas confirmadas o unidades distintas. Pasaron los casos en iPhone 18 Pro con iOS 27.3. La revisión independiente comprobó que la carga elegida se conserva con su variante.
