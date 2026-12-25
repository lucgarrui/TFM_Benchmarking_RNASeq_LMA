# Estado del proyecto (22-dic-2026)

## Fase experimental
| Herramienta | Entorno | Estado | Consumo CPU/RAM |
| :--- | :--- | :--- | :--- |
| Pizzly | Local (WSL2) | 9/9 | Pendiente de repetir con medición |
| STAR-Fusion | Clúster | 9/9 | Pendiente de repetir con medición |
| Arriba | Clúster | 9/9 | Medido |
| JAFFA | Clúster | THP1 hecho; 8 muestras en curso desde el 22-dic (≈ hasta 26-27 dic) | Medido |

## Siguiente
1. Esperar a JAFFA (no lanzar trabajos pesados en el clúster).
2. Repetir STAR-Fusion (clúster) y Pizzly (local) con `scripts/medicion/`.
3. Parseo y consolidado de JAFFA; métricas globales; tabla de recursos.
4. Memoria (entrega) y presentación (PEC 5: 13-ene-2027).

Guía de reproducción: `docs/REPRODUCIBILIDAD.md`. Decisiones metodológicas: `docs/notes.md`.
