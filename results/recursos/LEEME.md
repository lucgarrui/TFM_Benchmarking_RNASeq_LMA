# Recursos computacionales

- `resumen_recursos.tsv`: salida de `scripts/medicion/resumen_recursos.sh` sobre `results/tablas_crudas/` (GNU `time -v`; JAFFA incluye pico de disco).
- `star_desde_logs.tsv`: tiempo (wall) y RAM máxima de STAR en el flujo Arriba, recuperados de los logs `logs/<SRR>.log` del clúster. Los `star.time.txt` originales ya no existen, por lo que no hay CPU (user/sys) ni disco de STAR.
- `resumen_recursos_final.tsv`: tabla final por flujo (`scripts/medicion/combinar_flujos.R`). Arriba = STAR | Arriba en tubería: tiempo = el de la tubería (el `time` de Arriba, que espera a STAR), RAM = máximo de las dos etapas, CPU no disponible.
- Unidades: `rss_max_gb` en GiB (kbytes / 1048576).
