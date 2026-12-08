suppressPackageStartupMessages(library(readr))
ts <- read_tsv("data/true_set_LMA_hgnc.tsv", show_col_types = FALSE)

stopifnot(nrow(ts) == 13)
stopifnot(sum(ts$validation == "literature") == 11)
stopifnot(sum(ts$validation == "control_negativo") == 2)
stopifnot(all(c("PML::RARA", "RUNX1::RUNX1T1", "CBFB::MYH11",
                "KMT2A::MLLT3", "KMT2A::AFF1") %in% ts$driver_fusion))
stopifnot(all(is.na(ts$driver_fusion[ts$validation == "control_negativo"])))
stopifnot(sum(!is.na(ts$gene_5p_hgnc)) == 11)
stopifnot(sum(!is.na(ts$gene_3p_hgnc)) == 11)

cat("✅ Todos los tests de T1.2 han pasado\n")
