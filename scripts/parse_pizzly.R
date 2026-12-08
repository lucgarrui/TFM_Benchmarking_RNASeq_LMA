library(dplyr)
library(readr)

pizzly_file <- "test_pizzly_THP1_ensembl/pizzly_fusions.tsv"
if (!file.exists(pizzly_file)) stop("❌ No se encontró test_pizzly_THP1_ensembl/pizzly_fusions.tsv")

message("📄 Cargando Pizzly: ", pizzly_file)
pizzly_raw <- read_tsv(pizzly_file, show_col_types = FALSE)

pizzly_parsed <- pizzly_raw %>%
  mutate(
    sample = "SRR8616091",
    tool = "Pizzly",
    gene1 = gene_5p,
    gene2 = gene_3p,
    fusion_name = paste0(gene1, "::", gene2),
    spanning_pairs = as.numeric(paircount),
    spanning_reads = as.numeric(splitcount),
    confidence = "N/A"
  ) %>%
  select(sample, tool, fusion_name, gene1, gene2, spanning_pairs, spanning_reads, confidence)

dir.create("results", showWarnings = FALSE)
write_tsv(pizzly_parsed, "results/pizzly_parsed.tsv")
message("✅ Pizzly parseado con éxito en: results/pizzly_parsed.tsv")
print(head(pizzly_parsed))
