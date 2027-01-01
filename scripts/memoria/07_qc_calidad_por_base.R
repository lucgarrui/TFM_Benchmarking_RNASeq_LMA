# 07_qc_calidad_por_base.R - Calidad media por posición de las 18 lecturas (figura de QC) leída DIRECTAMENTE del informe
# multiqc_report.html (MultiQC 1.21). Los datos del gráfico «FastQC: Mean Quality Scores» van incrustados en el HTML,
# comprimidos con LZString (base64); aquí se descomprimen y se leen como JSON. No se ejecuta nada del HTML.
# Entrada: results/qc/multiqc_report.html  (copiar desde ~/TFM/multiqc_report.html o desde el clúster)
# Salidas: tabla_qc_calidad_por_base.tsv, fig_qc_calidad_por_base.{png,pdf}
source("scripts/memoria/00_comun.R")
suppressPackageStartupMessages({ library(ggplot2); library(jsonlite) })
F_HTML <- "results/qc/multiqc_report.html"
if (!file.exists(F_HTML)) stop("Falta ", F_HTML, ": copiar allí el informe multiqc_report.html.")

# ---- descompresor LZString (decompressFromBase64), transcrito de la implementación de referencia --------------
lz_decompress_b64 <- function(input) {
  key <- strsplit("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=", "")[[1]]
  vals <- match(strsplit(gsub("[^A-Za-z0-9+/=]", "", input), "")[[1]], key) - 1L
  n <- length(vals); reset <- 32L
  st <- new.env(); st$val <- vals[1]; st$pos <- reset; st$idx <- 2L
  readbits <- function(nb) {
    bits <- 0; power <- 1; maxp <- 2^nb
    while (power != maxp) {
      resb <- bitwAnd(st$val, st$pos); st$pos <- bitwShiftR(st$pos, 1L)
      if (st$pos == 0L) { st$pos <- reset; st$val <- if (st$idx <= n) vals[st$idx] else 0L; st$idx <- st$idx + 1L }
      if (resb > 0) bits <- bits + power
      power <- power * 2
    }
    bits
  }
  dict <- list("0", "1", "2"); dsize <- 4L; enlarge <- 4; nbits <- 3L
  nxt <- readbits(2)
  cc0 <- if (nxt == 0) intToUtf8(readbits(8)) else if (nxt == 1) intToUtf8(readbits(16)) else return("")
  dict[[4]] <- cc0; w <- cc0; out <- list(cc0); k <- 1L
  repeat {
    if (st$idx > n + 1L) return(paste(out[seq_len(k)], collapse = ""))
    c <- readbits(nbits)
    if (c == 0) { dict[[dsize + 1L]] <- intToUtf8(readbits(8)); dsize <- dsize + 1L; c <- dsize - 1L; enlarge <- enlarge - 1 }
    else if (c == 1) { dict[[dsize + 1L]] <- intToUtf8(readbits(16)); dsize <- dsize + 1L; c <- dsize - 1L; enlarge <- enlarge - 1 }
    else if (c == 2) return(paste(out[seq_len(k)], collapse = ""))
    if (enlarge == 0) { enlarge <- 2^nbits; nbits <- nbits + 1L }
    entry <- if (c < length(dict) + 0L && !is.null(dict[[c + 1L]])) dict[[c + 1L]] else if (c == dsize) paste0(w, substr(w, 1, 1)) else stop("LZString: dato corrupto")
    k <- k + 1L; out[[k]] <- entry
    dict[[dsize + 1L]] <- paste0(w, substr(entry, 1, 1)); dsize <- dsize + 1L; enlarge <- enlarge - 1; w <- entry
    if (enlarge == 0) { enlarge <- 2^nbits; nbits <- nbits + 1L }
  }
}

html <- paste(readLines(F_HTML, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
m <- regmatches(html, regexpr('id="mqc_compressed_plotdata">[^<]+', html))
stopifnot(length(m) == 1)
datos <- fromJSON(lz_decompress_b64(sub('^id="mqc_compressed_plotdata">', "", m)), simplifyVector = FALSE)
lineas <- datos$fastqc_per_base_sequence_quality_plot$datasets[[1]]$lines
q <- map_dfr(lineas, function(l) tibble(fichero = l$name,
                                        pos = map_dbl(l$data, 1), calidad = map_dbl(l$data, 2)))
q <- q %>% mutate(srr = sub("_[12]$", "", fichero), lectura = paste0("R", sub("^.*_", "", fichero))) %>%
  left_join(muestras, by = "srr") %>%
  mutate(linea = ifelse(cell_line %in% names(NOMBRE_LINEA), NOMBRE_LINEA[cell_line], cell_line))
stopifnot(n_distinct(q$fichero) == 18, !anyNA(q$linea))          # las 18 lecturas del panel
escribir(q %>% select(fichero, linea, lectura, pos, calidad), "tabla_qc_calidad_por_base")
p <- ggplot(q, aes(pos, calidad, group = fichero, colour = linea)) +
  annotate("rect", xmin = -Inf, xmax = Inf, ymin = 0, ymax = 20, fill = "#F4CCCC", alpha = 0.5) +
  annotate("rect", xmin = -Inf, xmax = Inf, ymin = 20, ymax = 28, fill = "#FFF2CC", alpha = 0.5) +
  annotate("rect", xmin = -Inf, xmax = Inf, ymin = 28, ymax = Inf, fill = "#D9EAD3", alpha = 0.5) +
  geom_line(linewidth = 0.5) + facet_wrap(~lectura) +
  scale_colour_manual(values = setNames(c("#0072B2", "#E69F00", "#009E73", "#CC79A7", "#56B4E9", "#D55E00", "#F0E442", "#999999", "#000000"),
                                        unique(q$linea)), name = NULL) +
  coord_cartesian(ylim = c(15, 38)) +
  labs(x = "Posición en la lectura (pb)", y = "Calidad media (Phred)") + tema_tfm
guardar(p, "fig_qc_calidad_por_base", w = 24, h = 10)
