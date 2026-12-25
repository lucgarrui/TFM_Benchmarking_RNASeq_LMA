# Notas Metodológicas - TFM: Benchmarking de Fusión en LMA

**Autora**: Lucía García Ruiz  
**Tutor**: Guerau Fernández Isern  
**Última actualización**: 22-dic-2026  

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
| Arriba | Alineamiento (*mapping-first*) | Clúster HPC UOC (STAR 2.7.11b + Arriba 2.5.1, `env_arriba`) |
| STAR-Fusion | Alineamiento (*mapping-first*) | Clúster HPC UOC (STAR-Fusion 1.7.0, librería CTAT GENCODE v44 Oct2023, `starfusion`) |
| Pizzly | Pseudoalineamiento (*k-meros*) | Local (WSL2; kallisto 0.46.1 + Pizzly 0.37.3, índice Ensembl 87, `pizzly_env`) |
| JAFFA | Alineamiento transcriptómico, modo *direct* (sin ensamblaje) | Clúster HPC UOC (JAFFA 2.5, BLAST+ 2.17.0, `env_jaffa`) |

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

### 3.1. Limitaciones de memoria en local
**Problema**: OOM (Out-Of-Memory) al cargar la librería CTAT de STAR-Fusion en local (16 GB RAM). Galaxy se descartó y no se usó en ninguna herramienta.
**Solución**: Migración de la carga pesada al **Clúster HPC de la UOC**.

### 3.2. Fallo del binario de STAR en el clúster
**Problema**: El ejecutable dinámico de STAR en el entorno Conda fallaba con `Illegal instruction` (incompatibilidad AVX2).
**Solución**: Uso del ejecutable estático oficial de STAR v2.7.11b (`~/fix_star/STAR`), sustituyendo el binario en el entorno Conda.

### 3.3. Fallo de JAFFA por OOM en BLAST
**Problema**: JAFFA divide el FASTA en bloques de 1.000.000 de líneas para BLAST, lo que excede la RAM disponible en WSL2.
**Solución (versión final, clúster)**: `blast_batch_size=100000` y un *wrapper* de `blastn` (4 hilos, BLAST+ 2.17.0; v1 con `ulimit -v 20 GB` y v2.1 del 24-dic-2026 con reintento por bloques ante fallos por señal; ver `scripts/cluster_as_run/` y `docs/log_jaffa.md`). La fragmentación manual y la ejecución en local/Docker quedaron descartadas.
**Estado**: THP1 completado en el clúster (11 h 48 min, 269 % CPU, 17,7 GB de RAM máx.; detecta *KMT2A::MLLT3* con confianza alta). Las 8 muestras restantes se lanzaron el 22-dic-2026 (≈4 días).

### 3.4. Persistencia de procesos
**Problema**: Cierres inesperados de WSL2 y de la terminal durante ejecuciones largas.
**Solución**: Uso de sesiones `tmux` en el clúster (`starfusion2`, `descargas`) y `nohup` en local.

---

## 4. Estado Actual del Benchmark

### 4.1. Ejecuciones completadas (22-dic-2026)
| Herramienta | Entorno | Muestras completadas | Estado |
| :--- | :--- | :--- | :--- |
| **STAR-Fusion** | Clúster | 9/9 | Completo (sin medición de recursos; se repetirá con medición) |
| **Arriba** | Clúster | 9/9 | Completo, con medición de CPU/RAM |
| **Pizzly** | Local | 9/9 | Completo (sin medición de recursos; se repetirá con medición) |
| **JAFFA** | Clúster | THP1 | 8 restantes en curso (lote desde el 22-dic) |

### 4.2. Validación en muestra control (THP1)
- **Arriba**: 100% sensibilidad, 1.06% precisión (*KMT2A::MLLT3* detectada).
- **Pizzly**: 100% sensibilidad, 0.08% precisión (*KMT2A::MLLT3* detectada).
- **STAR-Fusion**: *KMT2A::MLLT3* detectada con 81 *junction reads* y 33 *spanning fragments*. Anotada como `YES_LDAS`.
- **JAFFA** (2.5, modo *direct*, clúster): *KMT2A::MLLT3* detectada con confianza alta (48 pares y 17 lecturas que cruzan la unión). El resultado de la ejecución local previa (0 % de sensibilidad, 25 llamadas de baja confianza) se descarta; prevalece la ejecución en el clúster.

---

## 5. Próximos Pasos (hacia PEC 4: 07-ene-2027)

1. **Esperar al lote de JAFFA** (clúster, ≈ hasta 26-27 dic). No lanzar trabajos pesados mientras tanto.
2. **Repetir con medición** STAR-Fusion (clúster) y Pizzly (local) con `scripts/medicion/` y carpeta de salida nueva.
3. **Consolidación en R**: parsear JAFFA (9 muestras), unificar salidas y calcular sensibilidad, precisión y F1 (`scripts/evaluate_benchmark.R`).
4. **Tabla de recursos** con `scripts/medicion/resumen_recursos.sh`.
5. **Redacción de la Memoria** y **presentación** (PEC 5: 13-ene-2027).

---

## 6. Limitaciones del Estudio

*(Borrador a revisar)*

- **Consumo de recursos no homogéneo en las ejecuciones originales**: Pizzly y STAR-Fusion se ejecutaron sin medición; se repiten con medición y los resultados de fusiones no cambian. Pizzly corre en local (WSL2) y las demás en el clúster (4 CPU, ≈ 61 GB RAM), por lo que su consumo no es estrictamente comparable en tiempo.
- **Versiones**: STAR-Fusion 1.7.0 es anterior a las versiones recientes; los resultados dependen de la versión y de la librería CTAT v44.
- **Panel reducido** (9 líneas, 8 fusiones *driver* y 1 control negativo): las métricas por herramienta tienen poca potencia estadística.
- **STAR**: en el clúster se sustituyó el binario dinámico por el estático oficial v2.7.11b por incompatibilidad AVX2 (sección 3.2).

---

## 7. Reproducibilidad

Guía completa en [`docs/REPRODUCIBILIDAD.md`](REPRODUCIBILIDAD.md). Resumen: entornos exportados en `environments/`, scripts tal y como se ejecutaron en `scripts/cluster_as_run/`, scripts de medición en `scripts/medicion/`, tablas de fusiones crudas y parseadas en `results/`, y *true set* en `data/`.

---

*Documento de notas metodológicas del TFM. Para la memoria oficial, consultar los capítulos correspondientes.*

## JAFFA: Decisión de posponer al clúster (08-dic-2026)
- **Problema**: La ejecución de JAFFA en local (WSL2) falla sistemáticamente por OOM (Out-Of-Memory) en el paso de BLAST, incluso con la estrategia de fragmentación manual. El proceso mata la terminal y los contenedores.
- **Decisión**: Se pospone la ejecución de JAFFA para el final del proyecto. Si el tiempo lo permite, se intentará en el clúster de la UOC (61 GB RAM), donde no habrá problemas de memoria.
- **Prioridad en aquel momento**: Finalizar STAR-Fusion y Arriba.
- **Actualización (22-dic-2026)**: Se resolvió en el clúster (ver 3.3); THP1 completado y las 8 restantes en curso.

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
