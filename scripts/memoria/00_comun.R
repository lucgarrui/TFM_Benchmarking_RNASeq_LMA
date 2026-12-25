# 00_comun.R  -  Configuración y funciones comunes de los scripts de la memoria.
# Se carga con source() desde 01_tablas.R y 02_figuras.R. Ejecutar siempre desde la RAÍZ del repo.
suppressPackageStartupMessages({
  library(dplyr); library(readr); library(tidyr); library(stringr); library(purrr); library(tibble)
})

# ---- Rutas -----------------------------------------------------------------------------
DIR_CRUDAS <- "results/tablas_crudas"      # <etiqueta>/<SRR>/ (lo crea scripts/recoger_tablas.sh)
DIR_TABLAS <- "results/memoria/tablas"
DIR_FIGS   <- "results/memoria/figuras"
dir.create(DIR_TABLAS, showWarnings = FALSE, recursive = TRUE)
dir.create(DIR_FIGS,   showWarnings = FALSE, recursive = TRUE)

# Etiqueta de carpeta por herramienta (ajustar si se usan otras al recoger tablas)
ETIQUETAS <- c("STAR-Fusion" = "starfusion_medido", "Arriba" = "arriba",
               "Pizzly" = "pizzly_medido", "JAFFA" = "jaffa")
# Fichero de fusiones que prueba que la muestra SE EJECUTÓ con esa herramienta
FICHERO_FUSIONES <- c("STAR-Fusion" = "star-fusion.fusion_predictions.tsv", "Arriba" = "fusions.tsv",
                      "Pizzly" = NA_character_,   # Pizzly se lee de results/pizzly_parsed/
                      "JAFFA" = "jaffa_results.csv")
HERRAMIENTAS <- names(ETIQUETAS)

# ---- Panel y true set (Tabla del panel de la memoria) -----------------------------------
panel <- tribble(
  ~srr,          ~linea,      ~g1,      ~g2,
  "SRR8616091", "THP-1",     "KMT2A",  "MLLT3",
  "SRR8615687", "MV4-11",    "KMT2A",  "AFF1",
  "SRR8616218", "EOL-1",     "FIP1L1", "PDGFRA",
  "SRR8615343", "NB4",       "PML",    "RARA",
  "SRR8615361", "Kasumi-1",  "RUNX1",  "RUNX1T1",
  "SRR8615585", "ME-1",      "CBFB",   "MYH11",
  "SRR8615512", "OCI-AML2",  "KMT2A",  "AFDN",
  "SRR8615754", "U-937",     "PICALM", "MLLT10",
  "SRR8616133", "HL-60",     NA,       NA          # control negativo
) %>% mutate(driver = ifelse(is.na(g1), "—", paste0(g1, "::", g2)),
             par = ifelse(is.na(g1), NA, map2_chr(g1, g2, ~paste(sort(c(.x, .y)), collapse = "|"))))
drivers_par <- na.omit(panel$par)   # pares de driver del true set (sin orden 5'/3')

par_genes <- function(g1, g2) map2_chr(g1, g2, ~paste(sort(c(.x, .y)), collapse = "|"))

# ---- Lectura de llamadas -> formato común -------------------------------------------------
# Columnas: sample, tool, gene1, gene2, par, support_total
leer_llamadas <- function(tool, srr) {
  f <- if (tool == "Pizzly") file.path("results/pizzly_parsed", paste0(srr, "_pizzly.tsv"))  # ya versionado en el repo
       else file.path(DIR_CRUDAS, ETIQUETAS[[tool]], srr, FICHERO_FUSIONES[[tool]])
  if (!file.exists(f)) return(NULL)                     # sin ejecutar
  vacio <- tibble(sample = character(), tool = character(), gene1 = character(),
                  gene2 = character(), par = character(), support_total = numeric())
  if (tool == "STAR-Fusion") {
    x <- read_tsv(f, show_col_types = FALSE, comment = "")
    if (nrow(x) == 0) return(vacio)
    g <- str_split_fixed(x[[1]], "--", 2)
    tibble(sample = srr, tool = tool, gene1 = g[, 1], gene2 = g[, 2],
           support_total = x$JunctionReadCount + x$SpanningFragCount)
  } else if (tool == "Arriba") {
    x <- read_tsv(f, show_col_types = FALSE, comment = "")
    names(x) <- str_remove(names(x), "^#")
    if (nrow(x) == 0) return(vacio)
    tibble(sample = srr, tool = tool, gene1 = x$gene1, gene2 = x$gene2,
           support_total = x$split_reads1 + x$split_reads2 + x$discordant_mates)
  } else if (tool == "JAFFA") {
    x <- read_csv(f, show_col_types = FALSE)
    if (nrow(x) == 0) return(vacio)
    g <- str_split_fixed(x$`fusion genes`, "::", 2)
    tibble(sample = srr, tool = tool, gene1 = g[, 1], gene2 = g[, 2],
           support_total = x$`spanning pairs` + x$`spanning reads`)
  } else {  # Pizzly: TSV común de parse_pizzly.R (results/pizzly_parsed/<SRR>_pizzly.tsv)
    x <- read_tsv(f, show_col_types = FALSE)
    if (nrow(x) == 0) return(vacio)
    tibble(sample = srr, tool = tool, gene1 = x$gene1, gene2 = x$gene2, support_total = x$support_total)
  }
}

cargar_llamadas <- function() {
  res <- expand_grid(tool = HERRAMIENTAS, srr = panel$srr)
  res$datos <- map2(res$tool, res$srr, leer_llamadas)
  estado <- res %>% transmute(tool, sample = srr, ejecutada = !map_lgl(datos, is.null))
  llam <- bind_rows(compact(res$datos)) %>%
    mutate(par = par_genes(gene1, gene2)) %>%
    # una fila por par de genes y muestra: se conserva el mayor soporte
    group_by(sample, tool, par, gene1, gene2) %>% slice_max(support_total, n = 1, with_ties = FALSE) %>% ungroup() %>%
    group_by(sample, tool, par) %>% slice_max(support_total, n = 1, with_ties = FALSE) %>% ungroup()
  list(llamadas = llam, estado = estado)
}

# ---- Métricas ---------------------------------------------------------------------------
# Por herramienta y muestra EJECUTADA. FP(a): toda llamada distinta del driver esperado.
# FP(b) nivel driver: driver del true set notificado en una línea que no lo porta (incl. HL-60).
metricas_muestra <- function(llam, estado, umbral = 0) {
  estado %>% filter(ejecutada) %>% select(tool, sample) %>%
    left_join(panel %>% select(sample = srr, linea, driver, par_esp = par), by = "sample") %>%
    mutate(res = pmap(list(tool, sample, par_esp), function(t, s, pe) {
      l <- llam %>% filter(tool == t, sample == s, support_total >= umbral)
      tp <- !is.na(pe) && pe %in% l$par
      tibble(llamadas = nrow(l), TP = as.integer(tp), FN = as.integer(!is.na(pe) && !tp),
             FP_a = nrow(l) - as.integer(tp),
             FP_b = sum(l$par %in% drivers_par & !(l$par %in% pe)),
             soporte_driver = if (tp) max(l$support_total[l$par == pe]) else NA_real_)
    })) %>% unnest(res)
}

metricas_agregadas <- function(m, fp = "FP_a") {
  m %>% group_by(tool) %>%
    summarise(muestras = n(), llamadas = sum(llamadas), TP = sum(TP), FN = sum(FN),
              FP = sum(.data[[fp]]), .groups = "drop") %>%
    mutate(sensibilidad = TP / (TP + FN), precision = ifelse(TP + FP > 0, TP / (TP + FP), NA),
           F1 = ifelse(!is.na(precision) & precision + sensibilidad > 0,
                       2 * precision * sensibilidad / (precision + sensibilidad), NA))
}

# Formato español (coma decimal, punto de miles) para pegar en Word
fmt <- function(x, d = 3) ifelse(is.na(x), "—", format(round(x, d), nsmall = d, decimal.mark = ",", big.mark = "."))
fmt_int <- function(x) ifelse(is.na(x), "—", format(x, big.mark = ".", decimal.mark = ",", trim = TRUE))

# ---- Tema y paleta (Okabe-Ito, apta para daltonismo) -----------------------------------------
suppressPackageStartupMessages(library(ggplot2))
PAL <- c("STAR-Fusion" = "#0072B2", "Arriba" = "#E69F00", "Pizzly" = "#009E73", "JAFFA" = "#CC79A7")
tema_tfm <- theme_bw(base_size = 11) +
  theme(panel.grid.minor = element_blank(), strip.background = element_blank(),
        strip.text = element_text(face = "bold"), legend.position = "bottom")
guardar <- function(p, nombre, w = 16, h = 9) {      # cm; PNG 300 dpi + PDF vectorial
  ggsave(file.path(DIR_FIGS, paste0(nombre, ".png")), p, width = w, height = h, units = "cm", dpi = 300)
  ggsave(file.path(DIR_FIGS, paste0(nombre, ".pdf")), p, width = w, height = h, units = "cm")
}
escribir <- function(df, nombre) {
  write_tsv(df, file.path(DIR_TABLAS, paste0(nombre, ".tsv")))
  message("✔ ", nombre, ".tsv")
}
