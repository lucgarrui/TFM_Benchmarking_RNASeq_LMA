# 🧬 Benchmarking de Herramientas de Detección de Fusiones Génicas en RNA-Seq de Leucemia Mieloide Aguda (LMA)

**Autora:** Lucía García Ruiz  
**Institución:** Universitat Oberta de Catalunya (UOC)  
**Programa:** Máster Universitario en Análisis de Datos Ómicos  

---

## 📌 Descripción del Proyecto

Este repositorio contiene el pipeline bioinformático, los scripts de análisis y el entorno de evaluación reproducible desarrollados para el Trabajo de Final de Máster (TFM). El objetivo principal es evaluar y comparar la eficacia diagnóstica de **cuatro herramientas bioinformáticas de detección de fusiones génicas** representantes de los tres paradigmas algorítmicos dominantes en datos de RNA-Seq de Leucemia Mieloide Aguda (LMA):

1. **STAR-Fusion** (*Mapping-first* genómico con filtros CTAT).
2. **Arriba** (*Mapping-first* genómico basado en STAR).
3. **Pizzly** (Pseudoalineamiento por \\(k\\)-meros mediante Kallisto).
4. **JAFFA** (*Mapping-first* transcriptómico / Ensamblado *de novo*).

La evaluación se fundamenta en la capacidad de cada algoritmo para detectar la fusión *driver* oncogénica real frente al universo de llamadas secundarias (*passenger fusions* y artefactos), validándose sobre la muestra control **THP-1** (`SRR8616091`, portadora de \\(KMT2A::MLLT3\\)) y un panel representativo de muestras de LMA (Tamura et al., 2026; WHO 2022 / ELN 2022).

---

## 🏗️ Arquitectura de Ejecución Híbrida

* **Entorno Local (WSL2 / Ubuntu 22.04 LTS):** Control de calidad (*FastQC/MultiQC*), pseudoalineamiento (*Pizzly*), alineamiento transcriptómico (*JAFFA*) y parseo/estandarización en R a nomenclatura HGNC.
* **Clúster HPC UOC:** Alineamiento genómico pesado y filtrado complejo (*STAR-Fusion* con librería CTAT v44 de ~30 GB y *Arriba*), gestionados mediante tareas en segundo plano (`tmux`).

---

## 📂 Estructura del Repositorio

```text
TFM_Benchmarking_RNASeq_LMA/
├── README.md                      <-- Documentación principal y guía de reproducibilidad
├── .gitignore                     <-- Protección contra subida de datos masivos
├── environment_tools.yml          <-- Especificación de entornos Conda/Mamba
│
├── evaluate_THP1_local.R          <-- Script de evaluación estricta e independiente de THP-1
├── evaluate_benchmark.R           <-- Pipeline global de evaluación y métricas (TPR, PPV, F1)
├── qc_control.R                   <-- Control de calidad automatizado de lectura
│
├── parse_arriba.R                 <-- Parser y conversor a símbolos oficiales HGNC (Arriba)
├── parse_pizzly.R                 <-- Parser y conversor a símbolos oficiales HGNC (Pizzly)
├── parse_jaffa.R                  <-- Parser y conversor a símbolos oficiales HGNC (JAFFA)
│
├── docs/                          <-- Informes de seguimiento y notas del estado del proyecto
│   ├── ESTADO_PROYECTO.md
│   └── notes.md
│
└── results/                       <-- Tablas de resumen y resultados parseados (.tsv)
    ├── benchmark_summary_THP1.tsv
    ├── arriba_parsed.tsv
    ├── pizzly_parsed.tsv
    └── jaffa_parsed.tsv
