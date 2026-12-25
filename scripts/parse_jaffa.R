# parse_jaffa.R
# Convierte jaffa_results.csv (una muestra) al TSV común del benchmark.
# Uso: Rscript scripts/parse_jaffa.R <jaffa_results.csv> <salida.tsv> <SRR>
suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
})

args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 3) stop("Uso: Rscript parse_jaffa.R <jaffa_results.csv> <salida.tsv> <SRR>")
input_csv <- args[1]; output_tsv <- args[2]; sample_id <- args[3]
if (!file.exists(input_csv)) stop("No se encontró: ", input_csv)

message("Cargando JAFFA: ", input_csv)
raw <- read_csv(input_csv, show_col_types = FALSE)
message("Fusiones en el CSV: ", nrow(raw))

cols_out <- c("sample", "tool", "fusion_name", "gene1", "gene2",
              "spanning_pairs", "spanning_reads", "confidence", "support_total")

if (nrow(raw) == 0) {
  parsed <- as_tibble(setNames(replicate(length(cols_out), logical(0), simplify = FALSE), cols_out))
} else {
  # Una fila por contig: se conserva la de mayor soporte para cada par de genes
  parsed <- raw %>%
    transmute(
      sample = sample_id,
      tool = "JAFFA",
      fusion_name = `fusion genes`,
      gene1 = sub("::.*$", "", `fusion genes`),
      gene2 = sub("^.*::", "", `fusion genes`),
      spanning_pairs = as.numeric(`spanning pairs`),
      spanning_reads = as.numeric(`spanning reads`),
      confidence = classification,
      support_total = spanning_pairs + spanning_reads
    ) %>%
    group_by(sample, tool, fusion_name, gene1, gene2) %>%
    slice_max(support_total, n = 1, with_ties = FALSE) %>%
    ungroup() %>%
    arrange(desc(support_total))
}

dir.create(dirname(output_tsv), showWarnings = FALSE, recursive = TRUE)
write_tsv(parsed, output_tsv)
message("JAFFA parseado: ", output_tsv, " (", nrow(parsed), " fusiones)")
