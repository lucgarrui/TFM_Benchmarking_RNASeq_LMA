# T1.2: Curado del true set de Tamura 2026 para LMA
suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(org.Hs.eg.db)
})

stopifnot(file.exists("data/tamura_LMA.tsv"))
cat("Cargando data/tamura_LMA.tsv...\n")
tamura <- read_tsv("data/tamura_LMA.tsv", show_col_types = FALSE)

# Normalización HGNC: primero SYMBOL (oficial), luego ALIAS como fallback
normalizar_gen <- function(genes) {
  result <- rep(NA_character_, length(genes))
  valid <- !is.na(genes) & genes != "NA" & genes != ""
  if (any(valid)) {
    result[valid] <- suppressMessages(
      mapIds(org.Hs.eg.db, keys = genes[valid], column = "SYMBOL",
             keytype = "SYMBOL", multiVals = "first")
    )
    still_na <- valid & is.na(result)
    if (any(still_na)) {
      result[still_na] <- suppressMessages(
        mapIds(org.Hs.eg.db, keys = genes[still_na], column = "SYMBOL",
               keytype = "ALIAS", multiVals = "first")
      )
    }
  }
  result
}

cat("Normalizando genes a HGNC...\n")
true_set <- tamura %>%
  mutate(
    gene_5p = ifelse(driver_fusion == "NA", NA, sub("::.*", "", driver_fusion)),
    gene_3p = ifelse(driver_fusion == "NA", NA, sub(".*::", "", driver_fusion)),
    gene_5p_hgnc = normalizar_gen(gene_5p),
    gene_3p_hgnc = normalizar_gen(gene_3p)
  ) %>%
  dplyr::select(cell_line, depmap_id, disease_subtype, driver_fusion,
                gene_5p, gene_3p, gene_5p_hgnc, gene_3p_hgnc,
                pubmed_id, validation)

stopifnot(nrow(true_set) == 13)
stopifnot(sum(true_set$validation == "literature") == 11)
stopifnot(sum(true_set$validation == "control_negativo") == 2)

cat("Genes 5' mapeados a HGNC:", sum(!is.na(true_set$gene_5p_hgnc)), "/", nrow(true_set), "\n")
cat("Genes 3' mapeados a HGNC:", sum(!is.na(true_set$gene_3p_hgnc)), "/", nrow(true_set), "\n")

write_tsv(true_set, "data/true_set_LMA_hgnc.tsv", na = "NA")
cat("\nTrue set guardado en data/true_set_LMA_hgnc.tsv\n")
cat("Filas:", nrow(true_set), "\n")
cat("Líneas con fusión driver:", sum(true_set$validation == "literature"), "\n")
cat("Controles negativos:", sum(true_set$validation == "control_negativo"), "\n")

cat("\n--- sessionInfo ---\n")
print(sessionInfo())
