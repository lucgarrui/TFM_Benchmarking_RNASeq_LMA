# Notas Metodológicas - TFM: Benchmarking de Fusión en LMA

**Autora**: Lucía García Ruiz  
**Tutor**: Guerau Fernández Isern  
**Última actualización**: 08-dic-2026  

---

## 1. Diseño Experimental

### 1.1. Panel de muestras (9 líneas de LMA)
**Decisión**: Se seleccionaron 9 líneas celulares de LMA (8 con fusión *driver* + 1 control negativo) procedentes del *true set* de Tamura et al. (2026).

**Justificación**:
- Se partió de un panel inicial de 13 muestras (11 con fusión + 2 controles negativos).
- Se eliminaron **MONOMAC1** y **MOLM13** por redundancia: su fusión (*KMT2A::MLLT3*) ya estaba representada por THP1, que es la línea de referencia del panel.
- Se eliminaron **HNT34** (LMA atípica con *BCR::ABL1*) y **HEL9217** (control negativo duplicado con HL60).
- El panel final cubre las tres fusiones definitorias de entidad (*PML::RARA*, *RUNX1::RUNX1T1*, *CBFB::MYH11*), múltiples variantes de reordenamientos *KMT2A* (*MLLT3*, *AFF1*, *AFDN*), una fusión de tirosina cinasa (*FIP1L1::PDGFRA*) y una fusión menos frecuente (*PICALM::MLLT10*).

**Tabla de muestras**:
| Muestra | SRR | Fusión *Driver* | Tipo |
| :--- | :--- | :--- | :--- |
| THP1 | SRR8616091 | *KMT2A::MLLT3* | Driver |
| MV411 | SRR8615687 | *KMT2A::AFF1* | Driver |
| EOL1 | SRR8616218 | *FIP1L1::PDGFRA* | Driver |
| NB4 | SRR8615343 | *PML::RARA* | Driver |
| KASUMI1 | SRR8615361 | *RUNX1::RUNX1T1* | Driver |
| ME1 | SRR8615585 | *CBFB::MYH11* | Driver |
| OCIAML2 | SRR8615512 | *KMT2A::AFDN* | Driver |
| U937 | SRR8615754 | *PICALM::MLLT10* | Driver |
| HL60 | SRR8616133 | *(Sin fusión)* | Control negativo |

### 1.2. Herramientas evaluadas (panel de 4)
**Decisión**: Se evaluaron 4 herramientas representantes de los tres paradigmas algorítmicos principales.

| Herramienta | Paradigma | Entorno de ejecución |
| :--- | :--- | :--- |
| Arriba | Alineamiento (*mapping-first*) | Galaxy (usegalaxy.eu) |
| STAR-Fusion | Alineamiento (*mapping-first*) | Clúster HPC UOC |
| Pizzly | Pseudoalineamiento (*k-meros*) | Local (WSL2 + Ensembl 87/94) |
| JAFFA | Ensamblaje (*assembly-first*) | Local (Docker + fragmentación BLAST) |

**Justificación**: 
- **Genomon** fue descartado por falta de contenedor oficial estable y limitaciones de mantenimiento.
- El panel cubre los tres paradigmas, lo que permite comparar cómo el diseño algorítmico afecta a la detección de fusiones *driver*.

### 1.3. *True Set* de referencia
**Decisión**: Se utilizó el *true set* de Tamura et al. (2026) en lugar de Fusions4U.

**Justificación**:
- **Fusions4U** solo contenía 5 líneas de LMA, y 4 de ellas compartían la misma fusión (*KMT2A::MLLT3*). No cubría las fusiones definitorias de entidad.
- **Tamura 2026** ofrece 13 líneas de LMA con validación ortogonal (RT-PCR, Sanger, FISH) y consenso de ≥4 algoritmos. Incluye las fusiones clínicamente relevantes.
- Los nombres de genes se normalizaron a **HGNC** con `org.Hs.eg.db` para evitar discrepancias por sinónimos obsoletos.

---

## 2. Control de Calidad (QC)

**Decisión**: No se aplicó trimming a las muestras.

**Justificación**:
- El contenido de adaptadores es 0% en todas las muestras.
- La calidad en la región central (20-60 pb) es de Q25, suficiente para el alineamiento y la detección de fusiones.
- El *Fail* en composición de bases es un artefacto esperado del sesgo de cebado aleatorio (*random hexamer priming*).
- El trimming de las últimas bases podría reducir la longitud de las lecturas y, por tanto, la capacidad de detectar fusiones que requieren lecturas que crucen el punto de ruptura.

**Documentación completa**: Ver `docs/qc_resumen.md`.

---

## 3. Incidencias Técnicas y Soluciones

### 3.1. Limitaciones de memoria en local y Galaxy
**Problema**: OOM (Out-Of-Memory) al cargar la librería CTAT de STAR-Fusion en local (16 GB RAM) y en Galaxy (límite de HTCondor).
**Solución**: Migración de la carga pesada al **Clúster HPC de la UOC**.

### 3.2. Fallo del binario de STAR en el clúster
**Problema**: El ejecutable dinámico de STAR en el entorno Conda fallaba con `Illegal instruction` (incompatibilidad AVX2).
**Solución**: Uso del ejecutable estático oficial de STAR v2.7.11b (`~/fix_star/STAR`), sustituyendo el binario en el entorno Conda.

### 3.3. Fallo de JAFFA por OOM en BLAST
**Problema**: JAFFA divide el FASTA en bloques de 1.000.000 de líneas para BLAST, lo que excede la RAM disponible en WSL2.
**Solución**: Fragmentación manual del FASTA en bloques de 100.000 líneas y ejecución iterativa de `blastn`.
**Estado**: Validado en THP1. Pendiente de escalar a las 8 muestras restantes.

### 3.4. Persistencia de procesos
**Problema**: Cierres inesperados de WSL2 y de la terminal durante ejecuciones largas.
**Solución**: Uso de sesiones `tmux` en el clúster (`starfusion2`, `descargas`) y `nohup` en local.

---

## 4. Estado Actual del Benchmark

### 4.1. Ejecuciones completadas
| Herramienta | Muestras completadas | Muestras pendientes |
| :--- | :--- | :--- |
| **STAR-Fusion** | THP1, MV411, EOL1, NB4, KASUMI1, ME1 | OCIAML2, U937, HL60 |
| **Arriba** | THP1 | 8 restantes (pendiente de desbloquear en Galaxy) |
| **Pizzly** | THP1 | 8 restantes (pendiente de bucle en local) |
| **JAFFA** | THP1 | 8 restantes (pendiente de fragmentación BLAST) |

### 4.2. Validación en muestra control (THP1)
- **Arriba**: 100% sensibilidad, 1.06% precisión (*KMT2A::MLLT3* detectada).
- **Pizzly**: 100% sensibilidad, 0.08% precisión (*KMT2A::MLLT3* detectada).
- **STAR-Fusion**: *KMT2A::MLLT3* detectada con 81 *junction reads* y 33 *spanning fragments*. Anotada como `YES_LDAS`.
- **JAFFA**: 0% sensibilidad en modo *direct* (25 llamadas de baja confianza). No detectó *KMT2A::MLLT3*.

---

## 5. Próximos Pasos (hacia PEC 4: 07-ene-2027)

1. **Finalizar STAR-Fusion**: Completar las 3 muestras restantes en el clúster (OCIAML2, U937, HL60).
2. **Desbloquear Arriba**: Revisar error en Galaxy y relanzar sobre las 8 muestras restantes.
3. **Ejecutar Pizzly**: Lanzar el bucle en local para las 9 muestras.
4. **Escalar JAFFA**: Retomar la fragmentación de BLAST para las 8 muestras restantes (si el tiempo lo permite).
5. **Consolidación en R**:
   - Unificar salidas en `global_benchmark_summary.tsv`.
   - Calcular Sensibilidad, Precisión y F1-Score.
   - Generar figuras (UpSet plots, matrices de confusión).
6. **Redacción de la Memoria**: Capítulos de Resultados y Discusión.
7. **Preparación de la Presentación**: PEC 5 (13-ene-2027).

---

## 6. Limitaciones del Estudio

*(Sección pendiente de completar tras finalizar las ejecuciones)*

- **Limitación 1**: [Pendiente]
- **Limitación 2**: [Pendiente]
- **Limitación 3**: [Pendiente]

---

## 7. Reproducibilidad

- **Entornos**: `environment.yml` (herramientas CLI), `environment_R.yml` (R/Bioconductor).
- **Scripts**: `scripts/` (descarga, QC, parseo, evaluación).
- **Repositorio**: [GitHub - lucgarrui/TFM_Benchmarking_RNASeq_LMA](https://github.com/lucgarrui/TFM_Benchmarking_RNASeq_LMA).
- **Datos de referencia**: `data/tamura_LMA.tsv`, `data/true_set_LMA_hgnc.tsv`.

---

*Documento de notas metodológicas del TFM. Para la memoria oficial, consultar los capítulos correspondientes.*

## JAFFA: Decisión de posponer al clúster (08-dic-2026)
- **Problema**: La ejecución de JAFFA en local (WSL2) falla sistemáticamente por OOM (Out-Of-Memory) en el paso de BLAST, incluso con la estrategia de fragmentación manual. El proceso mata la terminal y los contenedores.
- **Decisión**: Se pospone la ejecución de JAFFA para el final del proyecto. Si el tiempo lo permite, se intentará en el clúster de la UOC (61 GB RAM), donde no habrá problemas de memoria.
- **Prioridad actual**: Finalizar STAR-Fusion y Arriba, que son las herramientas principales del panel.

## Resultados de Pizzly (08-dic-2026)
- **Muestras completadas**: 9/9.
- **Fusiones totales**: 25.187 (mucho ruido, como se esperaba).
- **Fusiones driver detectadas**:
  - THP1: KMT2A::MLLT3 (soporte 49) ✅
  - MV411: KMT2A::AFF1 (soporte 20) ✅
  - NB4: PML::RARA (soporte 176) ✅
  - KASUMI1: RUNX1::RUNX1T1 (soporte 369) ✅
  - ME1: CBFB::MYH11 (soporte 91) ✅
  - OCIAML2: KMT2A::AFDN (soporte 114) ✅
  - U937: MLLT10::PICALM (soporte 232, genes invertidos) ✅
  - HL60: sin fusión driver (correcto) ✅
- **Falso negativo**: EOL1 (FIP1L1::PDGFRA) no detectada. Es una fusión por deleción pequeña, difícil para pseudoalineamiento.

## Incidente de espacio en disco y recuperación (08-dic-2026)
- **Problema**: El disco C de Windows se llenó porque WSL2 no libera espacio automáticamente al borrar archivos dentro de Ubuntu.
- **Solución**: Se compactó el archivo `ext4.vhdx` con DiskPart, liberando 90 GB.
- **Estado**: El espacio en disco es suficiente para continuar. Se relanzó el `rsync` de los FASTQ en local (reanudable).
- **Lección**: Antes de operaciones largas, verificar el espacio en disco y compactar WSL2 si es necesario.

## STAR-Fusion: Resultados finales (09-dic-2026)
- **9/9 muestras completadas**.
- **Fusiones driver detectadas**:
  - THP1: KMT2A::MLLT3 ✅
  - MV411: KMT2A::AFF1 ✅
  - EOL1: FIP1L1::PDGFRA ✅
  - NB4: PML::RARA ✅
  - KASUMI1: RUNX1::RUNX1T1 ✅
  - ME1: CBFB::MYH11 ✅
  - OCIAML2: KMT2A::AFDN ✅
  - U937: MLLT10::PICALM ✅ (genes invertidos)
  - HL60: Sin fusión driver (correcto) ✅
- **Sensibilidad**: 8/8 fusiones driver detectadas (100%).
- **Especificidad**: HL60 sin fusiones driver (correcto).

## STAR-Fusion: Resultados finales consolidados (09-dic-2026)
- **Muestras completadas**: 9/9.
- **Fusiones totales**: 133.
- **Sensibilidad**: 8/8 fusiones driver detectadas (100%).
- **Especificidad**: HL60 sin fusiones driver (correcto).
- **Resumen por muestra**:
  - NB4: 33 fusiones, PML::RARA ✅
  - KASUMI1: 3 fusiones, RUNX1::RUNX1T1 ✅
  - OCIAML2: 22 fusiones, KMT2A::AFDN ✅
  - ME1: 10 fusiones, CBFB::MYH11 ✅
  - MV411: 5 fusiones, KMT2A::AFF1 ✅
  - U937: 35 fusiones, PICALM::MLLT10 ✅
  - THP1: 14 fusiones, KMT2A::MLLT3 ✅
  - HL60: 2 fusiones, control negativo ✅
  - EOL1: 9 fusiones, FIP1L1::PDGFRA ✅
- **Hallazgo clave**: STAR-Fusion detecta FIP1L1::PDGFRA en EOL1 (que Pizzly no detectó), lo que demuestra su mayor sensibilidad para deleciones intracromosómicas pequeñas.
