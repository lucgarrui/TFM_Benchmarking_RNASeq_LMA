# 07_qc_calidad_por_base.R - Calidad media por posición (figura de QC) desde la carpeta multiqc_data de MultiQC.
# Entrada: results/qc/multiqc_data/fastqc_per_base_sequence_quality_plot.txt  (fichero de MultiQC; NO está en el repositorio:
# copiarlo desde el clúster, ver memoria/guía). Si no existe, el script se detiene con un aviso.
# Salida: fig_qc_calidad_por_base.{png,pdf}
source("scripts/memoria/00_comun.R")
suppressPackageStartupMessages(library(ggplot2))
F <- "results/qc/multiqc_data/fastqc_per_base_sequence_quality_plot.txt"
if (!file.exists(F)) stop("Falta ", F, ". Copiar la carpeta multiqc_data de MultiQC (ver instrucciones).")
x <- read_tsv(F, show_col_types = FALSE)
names(x)[1] <- "fichero"
l <- x %>% pivot_longer(-fichero, names_to = "posicion", values_to = "calidad") %>%
  mutate(pos = readr::parse_number(posicion), srr = sub("_[12].*$", "", fichero),
         lectura = paste0("R", sub("^.*_([12]).*$", "\\1", fichero))) %>%
  left_join(muestras, by = "srr") %>% filter(!is.na(calidad))
p <- ggplot(l, aes(pos, calidad, group = fichero, colour = cell_line)) + geom_line(linewidth = 0.5) +
  geom_hline(yintercept = c(20, 28), linetype = "dashed", colour = "grey50") +
  facet_wrap(~lectura) + labs(x = "Posición en la lectura (pb)", y = "Calidad media (Phred)", colour = NULL) +
  theme_minimal(base_size = 10)
guardar(p, "fig_qc_calidad_por_base", w = 25, h = 10)
