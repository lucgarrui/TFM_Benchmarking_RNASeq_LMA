# parse_arriba.R
# Convierte fusions.tsv de Arriba (una muestra) al TSV común del benchmark.
# Uso: Rscript scripts/parse_arriba.R <fusions.tsv> <salida.tsv> <SRR>
#
# Arriba puede notificar varios genes por extremo ("GEN1,GEN2") y la distancia al gen
# entre paréntesis para breakpoints intergénicos ("GEN(12345)"). Se quita la distancia
# y se expande a una fila por combinación de genes (un mismo evento no cuenta dos veces:
# se conserva una fila por par de genes con el mayor soporte).
suppressPackageStartupMessages({
  library(dplyr); library(readr); library(tidyr); library(stringr); library(purrr); library(tibble)
})

args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 3) stop("Uso: Rscript parse_arriba.R <fusions.tsv> <salida.tsv> <SRR>")
input_tsv <- args[1]; output_tsv <- args[2]; sample_id <- args[3]
if (!file.exists(input_tsv)) stop("No se encontró: ", input_tsv)

message("Cargando Arriba: ", input_tsv)
raw <- read_tsv(input_tsv, show_col_types = FALSE, comment = "")   # la cabecera empieza por '#'
names(raw) <- str_remove(names(raw), "^#")
message("Fusiones en el fichero: ", nrow(raw))

cols_out <- c("sample", "tool", "fusion_name", "gene1", "gene2",
              "spanning_pairs", "spanning_reads", "confidence", "support_total")

limpiar <- function(x) {            # "A(123),B" -> c("A", "B")
  g <- str_split(str_remove_all(x, "\\([0-9]+\\)"), ",")[[1]]
  unique(g[g != ""])
}

if (nrow(raw) == 0) {
  parsed <- as_tibble(setNames(replicate(length(cols_out), logical(0), simplify = FALSE), cols_out))
} else {
  parsed <- raw %>%
    mutate(split_reads = split_reads1 + split_reads2,
           pares = discordant_mates,
           soporte = split_reads1 + split_reads2 + discordant_mates,
           g1 = map(gene1, limpiar), g2 = map(gene2, limpiar)) %>%
    select(g1, g2, split_reads, pares, soporte, confidence) %>%
    mutate(combos = map2(g1, g2, ~ expand_grid(gene1 = .x, gene2 = .y))) %>%
    select(-g1, -g2) %>% unnest(combos) %>%
    transmute(sample = sample_id, tool = "Arriba",
              fusion_name = paste0(gene1, "::", gene2), gene1, gene2,
              spanning_pairs = pares, spanning_reads = split_reads,
              confidence, support_total = soporte) %>%
    group_by(sample, tool, fusion_name, gene1, gene2) %>%
    slice_max(support_total, n = 1, with_ties = FALSE) %>% ungroup() %>%
    arrange(desc(support_total))
}

dir.create(dirname(output_tsv), showWarnings = FALSE, recursive = TRUE)
write_tsv(parsed, output_tsv)
message("Arriba parseado: ", output_tsv, " (", nrow(parsed), " fusiones)")
