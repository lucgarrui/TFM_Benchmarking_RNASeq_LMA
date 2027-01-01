# 06_qc.R - Tabla de control de calidad (FastQC/MultiQC) y figura resumen de lecturas y duplicación.
# Entrada: docs/qc_resumen_raw.tsv (métricas extraídas de MultiQC; 18 ficheros) + mis_muestras_LMA.txt.
# Salidas: tabla_qc.tsv, fig_qc_lecturas_duplicacion.{png,pdf}
source("scripts/memoria/00_comun.R")
suppressPackageStartupMessages(library(ggplot2))
qc <- read_tsv("docs/qc_resumen_raw.tsv", show_col_types = FALSE) %>%
  mutate(srr = sub("_[12]$", "", Muestra), lectura = paste0("R", sub(".*_", "", Muestra))) %>%
  left_join(muestras, by = "srr") %>%
  mutate(linea = ifelse(cell_line %in% names(NOMBRE_LINEA), NOMBRE_LINEA[cell_line], cell_line))
stopifnot(nrow(qc) == 18, !anyNA(qc$linea))
rango <- function(x) { x <- sort(unique(x)); if (length(x) == 1) as.character(x) else paste(min(x), max(x), sep = "-") }
resumen <- qc %>% group_by(srr, linea) %>%
  summarise(secuencias = first(Total_Sequencias), gc = rango(GC),
            dup = paste(fmt(Deduplicacion[lectura == "R1"], 1), fmt(Deduplicacion[lectura == "R2"], 1), sep = " / "),
            calidad = { q <- Calidad_por_base[order(lectura)]
                        if (all(q == "pass")) "Pass" else if (all(q == "fail")) "Fail" else "Pass / Fail" },
            adaptadores = ifelse(all(Adaptadores == "pass"), "Pass", "Revisar"), .groups = "drop") %>%
  arrange(match(srr, muestras$srr)) %>%
  transmute(`Línea` = linea, SRR = srr, `Secuencias por fichero` = format(secuencias, big.mark = ".", decimal.mark = ",", trim = TRUE),
            `% GC` = gc, `% Duplicación (R1 / R2)` = dup, `Calidad por base` = calidad, Adaptadores = adaptadores)
escribir(resumen, "tabla_qc")
fig <- qc %>% mutate(linea = factor(linea, levels = unique(resumen$`Línea`)))
p1 <- ggplot(fig %>% filter(lectura == "R1"), aes(x = linea, y = Total_Sequencias / 1e6)) +
  geom_col(fill = "#2F5F8F", width = 0.7) + labs(x = NULL, y = "Secuencias por fichero (millones)") +
  theme_minimal(base_size = 10) + theme(axis.text.x = element_text(angle = 45, hjust = 1))
p2 <- ggplot(fig, aes(x = linea, y = Deduplicacion, fill = lectura)) +
  geom_col(position = "dodge", width = 0.7) + scale_fill_manual(values = c(R1 = "#2F5F8F", R2 = "#E69F00"), name = NULL) +
  labs(x = NULL, y = "Duplicación (%)") + theme_minimal(base_size = 10) +
  theme(axis.text.x = element_text(angle = 45, hjust = 1), legend.position = "top")
if (requireNamespace("patchwork", quietly = TRUE)) {
  guardar(patchwork::wrap_plots(p1, p2, nrow = 1), "fig_qc_lecturas_duplicacion", w = 25, h = 10)
} else { guardar(p1, "fig_qc_lecturas", w = 13, h = 10); guardar(p2, "fig_qc_duplicacion", w = 13, h = 10) }
