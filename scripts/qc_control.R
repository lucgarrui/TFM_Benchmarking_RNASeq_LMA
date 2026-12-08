# qc_control.R
# Extrae métricas clave de los informes de FastQC/MultiQC y genera una tabla resumen
suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
})

multiqc_file <- "multiqc_data/multiqc_fastqc.txt"
if (!file.exists(multiqc_file)) stop("No se encuentra ", multiqc_file)

cat("Cargando métricas de FastQC desde MultiQC...\n")
datos <- read_tsv(multiqc_file, show_col_types = FALSE)

resumen <- datos %>%
  select(
    Muestra = Sample,
    Total_Sequencias = `Total Sequences`,
    Longitud = `Sequence length`,
    GC = `%GC`,
    Deduplicacion = total_deduplicated_percentage,
    Calidad_por_base = per_base_sequence_quality,
    Adaptadores = adapter_content
  ) %>%
  mutate(
    # Clasificación según la valoración del módulo de calidad
    Calidad = case_when(
      Calidad_por_base == "pass" ~ "Alta (Pass)",
      Calidad_por_base == "warn" ~ "Media (Warn)",
      Calidad_por_base == "fail" ~ "Baja (Fail)",
      TRUE ~ "Desconocida"
    )
  ) %>%
  arrange(Calidad, desc(Deduplicacion))

cat("\n--- RESUMEN DE CONTROL DE CALIDAD ---\n")
print(resumen)

write_tsv(resumen, "qc_resumen_automatizado.tsv")
cat("\nTabla guardada en qc_resumen_automatizado.tsv\n")

cat("\n--- VERIFICACIÓN DE UMBRALES ---\n")
if (any(resumen$Calidad_por_base == "fail", na.rm = TRUE)) {
  cat("⚠️ ATENCIÓN: Algunas muestras tienen 'fail' en calidad por base.\n")
  print(resumen %>% filter(Calidad_por_base == "fail"))
} else if (any(resumen$Calidad_por_base == "warn", na.rm = TRUE)) {
  cat("⚠️ Algunas muestras tienen 'warn' en calidad por base (revisar).\n")
  print(resumen %>% filter(Calidad_por_base == "warn"))
} else {
  cat("✅ Todas las muestras tienen 'pass' en calidad por base.\n")
}

if (any(resumen$Adaptadores == "fail", na.rm = TRUE)) {
  cat("⚠️ ATENCIÓN: Algunas muestras tienen 'fail' en contenido de adaptadores.\n")
  print(resumen %>% filter(Adaptadores == "fail"))
} else {
  cat("✅ Ninguna muestra tiene 'fail' en contenido de adaptadores.\n")
}
