library(dplyr)
library(readr)

arriba_file <- "test_arriba_THP1/fusions.tsv"
if (!file.exists(arriba_file)) stop("❌ No se encontró test_arriba_THP1/fusions.tsv")

message("📄 Cargando Arriba: ", arriba_file)
arriba_raw <- read_tsv(
  arriba_file, comment = "#", show_col_types = FALSE,
  col_names = c("gene1", "gene2", "strand1", "strand2", "breakpoint1", "breakpoint2", 
                "site1", "site2", "type", "direction1", "direction2", "split_reads1", 
                "split_reads2", "discordant_mates", "coverage1", "coverage2", 
                "confidence", "reading_frame", "tags", "retained_protein_domains")
)

arriba_parsed <- arriba_raw %>%
  mutate(
    sample = "SRR8616091",
    tool = "Arriba",
    fusion_name = paste0(gene1, "::", gene2),
    spanning_pairs = suppressWarnings(as.numeric(discordant_mates)),
    spanning_reads = suppressWarnings(as.numeric(split_reads1)) + suppressWarnings(as.numeric(split_reads2))
  ) %>%
  select(sample, tool, fusion_name, gene1, gene2, spanning_pairs, spanning_reads, confidence)

dir.create("results", showWarnings = FALSE)
write_tsv(arriba_parsed, "results/arriba_parsed.tsv")
message("✅ Arriba parseado con éxito en: results/arriba_parsed.tsv")
