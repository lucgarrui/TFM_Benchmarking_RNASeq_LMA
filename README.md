# Benchmarking de herramientas de detección de fusiones génicas en RNA-Seq de LMA

**Autora:** Lucía García Ruiz · **Institución:** Universitat Oberta de Catalunya (UOC) · **Máster en Análisis de Datos Ómicos**

Trabajo de Fin de Máster: benchmarking comparativo y reproducible de cuatro herramientas de detección de fusiones génicas en RNA-Seq pareado de 9 líneas celulares de leucemia mieloide aguda (CCLE/SRA), evaluadas frente al *true set* de Tamura et al., *Precis. Oncol.*, 2026. Métricas: sensibilidad, precisión, F1 y consumo de CPU/RAM/disco.

## Herramientas

| Herramienta | Paradigma | Dónde se ejecutó |
| :--- | :--- | :--- |
| STAR-Fusion 1.7.0 | Alineamiento (*mapping-first*), librería CTAT GENCODE v44 | Clúster HPC UOC |
| Arriba 2.5.1 | Alineamiento (*mapping-first*, STAR) | Clúster HPC UOC |
| Pizzly 0.37.3 (kallisto 0.46.1) | Pseudoalineamiento por k-meros | Local (WSL2) |
| JAFFA 2.5 (modo *direct*) | Alineamiento transcriptómico, sin ensamblaje | Clúster HPC UOC |

## Cómo reproducir
Ver **[`docs/REPRODUCIBILIDAD.md`](docs/REPRODUCIBILIDAD.md)** (reproducción rápida desde las tablas guardadas y reproducción completa desde SRA).

## Estructura
```text
├── README.md
├── mis_muestras_LMA.txt            Panel: SRR y nombre de las 9 líneas
├── environment*.yml                Resumen de versiones; entornos completos en environments/
├── environments/{cluster,local}/   Exportaciones conda de cada entorno
├── data/                           True set (Tamura 2026) y Fusions4U
├── scripts/
│   ├── run_downloads.sh, script_download_one.sh, run_QC.sh   Descarga y QC
│   ├── run_true_set.R, qc_control.R                           True set y QC
│   ├── parse_{pizzly,starfusion,arriba,jaffa}.R               Parseo a formato común (HGNC)
│   ├── evaluate_benchmark.R, evaluate_THP1_local.R            Métricas
│   ├── memoria/                    Tablas (TSV) y figuras de la memoria a partir de las tablas crudas
│   ├── cluster_as_run/             Scripts tal y como se ejecutaron en el clúster (Arriba, JAFFA, STAR-Fusion)
│   ├── medicion/                   Ejecución con medición de CPU/RAM/disco y resumen de recursos
│   └── exportar_entornos.sh
├── parse_all_pizzly.sh, parse_all_starfusion.sh
├── results/                        Tablas de fusiones (crudas y parseadas) y recursos; lo pesado se ignora
├── tests/verify_true_set.R
└── docs/                           notes.md (decisiones), REPRODUCIBILIDAD.md, ESTADO_PROYECTO.md, qc_resumen.md
```
