# Control de Calidad (QC) del Panel de Muestras

**Fecha**: 08-dic-2026  
**Herramientas**: FastQC (v0.12.1) + MultiQC (v1.21)  
**Panel**: 9 líneas celulares de LMA (Tamura et al., 2026)  
**Total de archivos analizados**: 18 (9 muestras × 2 archivos paired-end)

---

## 1. Resumen de métricas por muestra

| Muestra | SRR | Total Reads | Longitud (pb) | %GC | Deduplicación (%) | Calidad (FastQC) | Adaptadores |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| NB4 | SRR8615343 | 97,937,383 | 101 | 49-50 | 57.3 / 71.3 | Fail (esperado) | Pass (0%) |
| KASUMI1 | SRR8615361 | 88,316,673 | 101 | 47-48 | 63.7 / 67.2 | Pass / Fail | Pass (0%) |
| OCIAML2 | SRR8615512 | 91,984,589 | 101 | 49 | 74.4 / 76.8 | Fail (esperado) | Pass (0%) |
| ME1 | SRR8615585 | 67,621,672 | 101 | 50 | 70.7 / 71.0 | Pass | Pass (0%) |
| MV411 | SRR8615687 | 98,260,771 | 101 | 50 | 64.9 / 67.1 | Pass | Pass (0%) |
| U937 | SRR8615754 | 84,324,099 | 101 | 50 | 70.7 / 72.3 | Pass | Pass (0%) |
| THP1 | SRR8616091 | 81,423,963 | 101 | 50 | 74.5 / 75.6 | Fail (esperado) | Pass (0%) |
| HL60 | SRR8616133 | 80,733,680 | 101 | 49 | 45.2 / 51.4 | Fail (esperado) | Pass (0%) |
| EOL1 | SRR8616218 | 131,215,149 | 101 | 50-51 | 71.9 / 73.2 | Fail (R2 <Q20 al final) | Pass (0%) |

---

## 2. Interpretación de los módulos de FastQC

### 2.1. Per Base Sequence Quality (Calidad por base)

- **Observación general**: Todas las muestras presentan una curva con la misma forma: comienzan en un Phred score de 26-28, alcanzan un máximo en la posición ~18, y decaen progresivamente hacia el extremo 3'. La calidad media en las posiciones centrales (20-60 pb) es de **Q25 (zona amarilla)**.
- **Caída al final**: La mayoría de las muestras caen a Q20-Q25 en las últimas posiciones. Esto es un **artefacto técnico universal** de la secuenciación Illumina (agotamiento de reactivos, desfase de fases), no un problema biológico.
- **Muestra EOL1 (R2)**: Es la única que alcanza la zona roja (**<Q20**) en las últimas 20 pb. Sin embargo, su archivo R1 tiene una calidad aceptable (Q25 en la zona central), y las herramientas de detección de fusiones utilizan ambos archivos paired-end de forma conjunta.

**Interpretación**: FastQC marca este módulo como `Fail` porque su umbral por defecto exige que la mediana sea >Q25 en todas las posiciones. En RNA-Seq de líneas celulares, una calidad Q25 en la zona central es **suficiente para el alineamiento** y para la detección de fusiones, ya que el punto de ruptura de la fusión suele estar en posiciones centrales de la lectura.

### 2.2. Per Sequence Quality Scores (Calidad media por lectura)

- **Observación**: Solo la muestra **EOL1 (R2)** muestra `Fail` en este módulo. Esto indica que hay una mayor proporción de lecturas con calidad media baja en ese archivo concreto.
- **Interpretación**: No invalida la muestra completa, ya que R1 tiene una calidad aceptable. Además, las herramientas de fusión priorizan las lecturas que cruzan el punto de ruptura, que suelen ser de alta calidad.

### 2.3. Per Base Sequence Content (Composición de bases)

- **Observación**: **Todas las muestras** muestran `Fail` en este módulo. Se observan picos en las primeras 10-20 pb.
- **Interpretación**: Es un **artefacto esperado** del **sesgo de cebado aleatorio** (random hexamer priming) intrínseco a la preparación de librerías de RNA-Seq. **No se corrige con trimming** y no afecta al alineamiento ni a la detección de fusiones.

### 2.4. Adapter Content (Contenido de adaptadores)

- **Observación**: **Todas las muestras** muestran `Pass` (0% o muy bajo).
- **Interpretación**: No hay contaminación por adaptadores. **No se requiere trimming de adaptadores**.

### 2.5. Sequence Duplication Levels (Duplicación)

- **Observación**: Los valores de deduplicación oscilan entre el **45% y el 77%**.
- **Interpretación**: Es un rango normal en líneas celulares, donde ciertos transcritos (actina, ubiquitina, etc.) se expresan a niveles muy altos y generan duplicados técnicos.

---

## 3. Decisión metodológica

Dado que:

1. **No hay contaminación por adaptadores** (0% en todas las muestras).
2. La **calidad en la región central (20-60 pb) es de Q25**, suficiente para el alineamiento y la detección de fusiones.
3. El **`Fail` en composición de bases es un artefacto esperado** del RNA-Seq (sesgo de cebado aleatorio).
4. La única muestra con un `Fail` adicional (**EOL1 R2**) tiene un R1 de calidad aceptable.

**Se decide NO aplicar trimming y NO descartar ninguna muestra.** El trimming de las últimas bases (donde la calidad es menor) podría reducir la longitud de las lecturas y, por tanto, la capacidad de detectar fusiones que requieren lecturas que crucen el punto de ruptura.

---

## 4. Archivos generados

- **Informes individuales de FastQC**: `qc_final/` (18 HTML + 18 ZIP).
- **Informe consolidado de MultiQC**: `multiqc_report.html`.
- **Tabla de métricas**: `docs/qc_resumen_raw.tsv` (datos crudos extraídos de MultiQC).

---

*Documento generado para el TFM: Benchmarking de herramientas de detección de fusiones génicas en LMA (UOC, 2026).*
