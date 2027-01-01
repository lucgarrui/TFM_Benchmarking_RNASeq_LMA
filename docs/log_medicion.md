# Registro de las mediciones de consumo (CPU / RAM / disco)

Las mediciones se hicieron con GNU `time -v` y un monitor de disco (`scripts/medicion/lib_medicion.sh`).
Solo se midió por completo la muestra THP-1 (SRR8616091); el resto de muestras no se repitió para ahorrar
tiempo de clúster y el consumo de las demás se declara como estimación (o, en Arriba, parcial y recuperado de logs).

| Herramienta | Dónde | Datos en el repo | Medición |
|---|---|---|---|
| STAR-Fusion 1.7.0 | Clúster | `results/tablas_crudas/starfusion_medido/SRR8616091/` | THP-1 completa, en dos partes (ver abajo) |
| STAR \| Arriba 2.5.1 | Clúster | `results/tablas_crudas/arriba_medido/SRR8616091/` | THP-1 completa; 8 muestras restantes parciales (`results/recursos/star_desde_logs.tsv`) |
| kallisto + Pizzly | Local (WSL2) | `results/tablas_crudas/pizzly_medido/SRR8616091/` | THP-1 completa |
| JAFFA 2.5 (direct) | Clúster | `results/tablas_crudas/jaffa/<SRR>/` | 9 muestras |

## Cómo se agrega el consumo (`scripts/medicion/combinar_flujos.R`)
- Etapas secuenciales (kallisto → pizzly; parte 1 → parte 2 de STAR-Fusion): reloj y CPU se suman; RAM y disco, máximo.
- STAR | Arriba corren a la vez (tubería): reloj = el de la tubería; CPU = suma de ambos procesos; RAM = suma de los máximos de STAR y Arriba (cota superior de la RAM simultánea).
- `starfusion.time.txt` es una copia de `parte1_starfusion.time.txt`; no se cuenta dos veces.

## Incidencia de STAR-Fusion en THP-1 (1-ene-2027)
1. La primera ejecución medida (parte 1, 4 h 37 min, 37,7 GiB, 15,5 GiB de disco) terminó con código 2 en la fase final: la
   librería CTAT del clúster (`~/TFM_scripts/refs/ctat_genome_lib_build_dir`) estaba incompleta (faltaban los ficheros
   `trans.blast.*.dbm`); la librería plug-n-play original ya no estaba en el clúster.
2. Se completó la librería con los ficheros que faltaban de `GRCh38_gencode_v44_CTAT_lib_Oct292023.plug-n-play`
   (misma versión que la ejecución original), sin sobrescribir los existentes:
   ```bash
   U=https://data.broadinstitute.org/Trinity/CTAT_RESOURCE_LIB/GRCh38_gencode_v44_CTAT_lib_Oct292023.plug-n-play.tar.gz
   wget -qO- $U | tar -xzv --skip-old-files --strip-components=1 -C ~/TFM_scripts/refs
   ```
   (la URL con `__genome_libs_StarFv1.10/` da 404; la descarga terminó sin errores).
3. Se reanudó desde los puntos de control de STAR (`scripts/medicion/reanudar_starfusion.sh`); esa parte 2 dura 2 min 28 s.
4. Consumo total THP-1: reloj 16 773 s (4 h 39 min; no incluye el intervalo entre partes), CPU 51 440 s (307 %), RAM 37,7 GiB, disco 15,5 GiB.

Comprobación de resultados: la tabla de fusiones medida contiene las mismas 14 fusiones que la ejecución original
(`starfusion_original`), con *KMT2A--MLLT3* en 77 lecturas de unión y 33 fragmentos de soporte.
Las métricas de detección usan la ejecución original.
