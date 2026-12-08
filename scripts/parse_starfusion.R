# parse_starfusion.R
# Convierte el archivo de STAR-Fusion a un TSV tabular común
# Uso: Rscript parse_starfusion.R <input.tsv> <output.tsv>
suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
})

args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 2) {
  stop("Uso: Rscript parse_starfusion.R <input.tsv> <output.tsv>")
}
input_tsv <- args[1]
output_tsv <- args[2]

cat("Cargando:", input_tsv, "\n")
datos <- read_tsv(input_tsv, show_col_types = FALSE)

# Extraer el nombre de la muestra (asumiendo que el archivo está en una carpeta llamada SRRxxxxxxx_starfusion)
sample_name <- basename(dirname(input_tsv))
sample_name <- sub("_starfusion$", "", sample_name)

df <- datos %>%
  transmute(
    sample = sample_name,
    tool = "STAR-Fusion",
    fusion_name = `#FusionName`,
    gene1 = sapply(strsplit(`#FusionName`, "--"), `[`, 1),
    gene2 = sapply(strsplit(`#FusionName`, "--"), `[`, 2),
    spanning_pairs = as.numeric(SpanningFragCount),
    spanning_reads = as.numeric(JunctionReadCount),
    confidence = annots
  ) %>%
  mutate(
    support_total = spanning_pairs + spanning_reads
  ) %>%
  arrange(desc(support_total))

write.table(df, output_tsv, sep = "\t", row.names = FALSE, quote = FALSE)
cat("TSV guardado en:", output_tsv, "\n")
cat("Filas:", nrow(df), "\n")
