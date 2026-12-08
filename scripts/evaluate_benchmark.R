library(dplyr)
library(readr)

load_parsed <- function(filepath) {
  if (file.exists(filepath)) read_tsv(filepath, show_col_types = FALSE) else NULL
}

arriba <- load_parsed("results/arriba_parsed.tsv")
pizzly <- load_parsed("results/pizzly_parsed.tsv")
jaffa  <- load_parsed("results/jaffa_parsed.tsv")

evaluate_caller <- function(df, tool_name) {
  if (is.null(df) || nrow(df) == 0) {
    return(tibble(Tool = tool_name, Total_Calls = 0, TP = 0, FP = 0, Sensitivity = 0, Precision = 0))
  }
  
  driver_genes1 <- c("KMT2A", "MLL", "ENSG00000118058")
  driver_genes2 <- c("MLLT3", "AF9", "ENSG00000148303")
  
  df_evaluated <- df %>%
    mutate(
      by_gene = (gene1 %in% driver_genes1 & gene2 %in% driver_genes2) |
                (gene2 %in% driver_genes1 & gene1 %in% driver_genes2),
      by_chrom = if ("chrom1" %in% names(.)) {
        (chrom1 %in% c("chr11", "11") & chrom2 %in% c("chr9", "9")) |
        (chrom1 %in% c("chr9", "9") & chrom2 %in% c("chr11", "11"))
      } else FALSE,
      is_driver = by_gene | by_chrom
    )
  
  df_evaluated %>%
    summarise(
      Tool = tool_name,
      Total_Calls = n(),
      TP = sum(is_driver),
      FP = sum(!is_driver),
      Sensitivity = ifelse(TP > 0, 1.0, 0.0),
      Precision = round(TP / Total_Calls, 4)
    )
}

summary_table <- bind_rows(
  evaluate_caller(arriba, "Arriba"),
  evaluate_caller(pizzly, "Pizzly"),
  evaluate_caller(jaffa, "JAFFA")
)

write_tsv(summary_table, "results/benchmark_summary.tsv")
message("\n=== RESUMEN COMPARATIVO DEL BENCHMARK (MUESTRA THP-1) ===")
print(summary_table)
