library(dplyr)
library(readr)

jaffa_file <- "results/jaffa/jaffa_results.csv"
if (!file.exists(jaffa_file)) stop("❌ No se encontró jaffa_results.csv")

message("📄 Cargando JAFFA: ", jaffa_file)
jaffa_raw <- read_csv(jaffa_file, show_col_types = FALSE)

jaffa_parsed <- jaffa_raw %>%
  mutate(
    sample = "SRR8616091",
    tool = "JAFFA",
    fusion_name = `fusion genes`,
    gene1 = sub("::.*$", "", `fusion genes`),
    gene2 = sub("^.*::", "", `fusion genes`),
    chrom1 = chrom1,
    chrom2 = chrom2,
    spanning_pairs = as.numeric(`spanning pairs`),
    spanning_reads = as.numeric(`spanning reads`),
    confidence = classification
  ) %>%
  select(sample, tool, fusion_name, gene1, gene2, chrom1, chrom2, spanning_pairs, spanning_reads, confidence)

dir.create("results", showWarnings = FALSE)
write_tsv(jaffa_parsed, "results/jaffa_parsed.tsv")
message("✅ JAFFA parseado con éxito en: results/jaffa_parsed.tsv")
print(head(jaffa_parsed))
