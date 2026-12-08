# parse_pizzly.R
# Convierte el JSON de Pizzly a un TSV tabular
# Uso: Rscript parse_pizzly.R <input.json> <output.tsv>
suppressPackageStartupMessages({
  library(jsonlite)
  library(dplyr)
})

args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 2) {
  stop("Uso: Rscript parse_pizzly.R <input.json> <output.tsv>")
}
input_json <- args[1]
output_tsv <- args[2]

cat("Cargando:", input_json, "\n")
pizzly <- fromJSON(input_json, simplifyVector = FALSE)

genes <- pizzly$genes
cat("Fusiones encontradas en el JSON:", length(genes), "\n")

if (length(genes) == 0) {
  df <- data.frame(
    sample = character(),
    tool = character(),
    fusion_name = character(),
    gene1 = character(),
    gene2 = character(),
    spanning_pairs = numeric(),
    spanning_reads = numeric(),
    confidence = character(),
    stringsAsFactors = FALSE
  )
} else {
  df <- data.frame(
    sample = basename(dirname(input_json)),
    tool = "Pizzly",
    fusion_name = sapply(genes, function(x) paste(x$geneA$name, x$geneB$name, sep = "::")),
    gene1 = sapply(genes, function(x) x$geneA$name),
    gene2 = sapply(genes, function(x) x$geneB$name),
    spanning_pairs = sapply(genes, function(x) as.numeric(x$paircount)),
    spanning_reads = sapply(genes, function(x) as.numeric(x$splitcount)),
    confidence = "N/A",
    stringsAsFactors = FALSE
  )
}

df$support_total <- df$spanning_pairs + df$spanning_reads
df <- df %>% arrange(desc(support_total))

write.table(df, output_tsv, sep = "\t", row.names = FALSE, quote = FALSE)
cat("TSV guardado en:", output_tsv, "\n")
cat("Filas:", nrow(df), "\n")
