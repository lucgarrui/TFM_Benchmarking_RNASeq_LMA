# 01_tablas.R - Tablas de resultados de la memoria (TSV listos para copiar a Word).
# Uso (desde la raíz del repo):  Rscript scripts/memoria/01_tablas.R
source("scripts/memoria/00_comun.R")
d <- cargar_llamadas(); llam <- d$llamadas; estado <- d$estado

# Estado de ejecución: distingue "sin ejecutar" de "sin fusiones detectadas"
est <- estado %>% left_join(panel %>% select(sample = srr, linea), by = "sample") %>%
  pivot_wider(id_cols = c(sample, linea), names_from = tool, values_from = ejecutada)
escribir(est, "estado_ejecucion")
message("Muestras ejecutadas por herramienta: ",
        paste(names(ETIQUETAS), colSums(est[names(ETIQUETAS)]), sep = "=", collapse = ", "))

m <- metricas_muestra(llam, estado)
escribir(m, "metricas_por_muestra")

# --- Tablas por herramienta: llamadas totales, driver detectada, soporte (Tablas STAR-Fusion/Pizzly/Arriba/JAFFA)
for (t in HERRAMIENTAS) {
  tb <- panel %>% select(sample = srr, Línea = linea, `Fusión driver esperada` = driver) %>%
    left_join(m %>% filter(tool == t) %>% select(sample, llamadas, TP, FN, soporte_driver), by = "sample") %>%
    mutate(`Llamadas totales` = ifelse(is.na(llamadas), "[SIN EJECUTAR]", fmt_int(llamadas)),
           `Driver detectada` = case_when(is.na(llamadas) ~ "[SIN EJECUTAR]",
                                          `Fusión driver esperada` == "—" ~ ifelse(llamadas >= 0, "0 driver (control)", ""),
                                          TP == 1 ~ "Sí", TRUE ~ "No (FN)"),
           `Soporte driver` = ifelse(is.na(soporte_driver), "—", fmt_int(soporte_driver))) %>%
    select(Línea, `Fusión driver esperada`, `Llamadas totales`, `Driver detectada`, `Soporte driver`)
  escribir(tb, paste0("tabla_", str_replace_all(tolower(t), "-", "")))
}

# --- Métricas agregadas (ambas definiciones de FP)
for (fp in c("FP_a", "FP_b")) {
  a <- metricas_agregadas(m, fp)
  out <- a %>% transmute(Herramienta = tool, `Muestras ejecutadas` = muestras, Llamadas = fmt_int(llamadas),
                         TP, FN, FP = fmt_int(FP), Sensibilidad = fmt(sensibilidad), Precisión = fmt(precision, 4),
                         `F1-Score` = fmt(F1, 4))
  escribir(out, paste0("tabla_metricas_", ifelse(fp == "FP_a", "FPa_todas", "FPb_nivel_driver")))
}

# --- Efecto del umbral de soporte en THP-1 (SRR8616091)
umbrales <- c(0, 3, 10, 20)
thp <- map_dfr(umbrales, function(u) {
  metricas_muestra(llam, estado, u) %>% filter(sample == "SRR8616091") %>%
    transmute(Herramienta = tool, `Soporte mínimo` = ifelse(u == 0, "Sin umbral", paste0("≥ ", u)),
              umbral = u, Llamadas = llamadas, TP, FP = FP_a,
              precision = ifelse(TP + FP > 0, TP / (TP + FP), NA),
              F1 = ifelse(!is.na(precision) & TP > 0, 2 * precision * 1 / (precision + 1), NA))
})
escribir(thp %>% mutate(Precisión = fmt(precision, 4), `F1-Score` = fmt(F1, 4)) %>% select(-umbral, -precision, -F1),
         "tabla_umbral_THP1")
write_tsv(thp, file.path(DIR_TABLAS, "umbral_THP1_numerico.tsv"))   # para la figura

# --- Recursos: lee los *.time.txt (GNU time -v) de results/tablas_crudas
leer_time <- function(f) {
  l <- read_lines(f)
  val <- function(p) { x <- str_subset(l, p); if (!length(x)) NA_character_ else str_trim(str_remove(x[1], "^.*?: ")) }
  el <- val("Elapsed \\(wall"); pp <- as.numeric(str_split(el, ":")[[1]])
  wall <- if (length(pp) == 3) pp[1] * 3600 + pp[2] * 60 + pp[3] else pp[1] * 60 + pp[2]
  tibble(fichero = f, etapa = str_remove(basename(f), "\\.time\\.txt$"),
         sample = str_extract(f, "SRR[0-9]+"), wall_s = wall,
         cpu_s = as.numeric(val("User time")) + as.numeric(val("System time")),
         cpu_pct = as.numeric(str_remove(val("Percent of CPU"), "%")),
         rss_gb = as.numeric(val("Maximum resident")) / 1048576,
         exit = as.integer(val("Exit status")))
}
tf <- list.files(DIR_CRUDAS, pattern = "\\.time\\.txt$", recursive = TRUE, full.names = TRUE)
if (length(tf)) {
  r <- map_dfr(tf, leer_time) %>% filter(is.na(exit) | exit == 0) %>%   # descarta ejecuciones fallidas
    mutate(tool = case_when(etapa == "starfusion" ~ "STAR-Fusion", etapa %in% c("star", "arriba") ~ "Arriba",
                            etapa %in% c("kallisto", "pizzly") ~ "Pizzly", etapa == "jaffa" ~ "JAFFA"))
  rec <- r %>% filter(!is.na(tool)) %>% group_by(tool, sample) %>%    # etapas de una herramienta se suman (RAM: máximo)
    summarise(wall_h = sum(wall_s) / 3600, cpu_h = sum(cpu_s) / 3600, rss_gb = max(rss_gb), .groups = "drop")
  escribir(rec, "recursos_por_muestra")
  rm_ <- function(x, d = 1) sprintf("%s (%s–%s)", fmt(median(x), d), fmt(min(x), d), fmt(max(x), d))
  escribir(rec %>% group_by(tool) %>% summarise(`Muestras medidas` = n(), `Tiempo de reloj, h` = rm_(wall_h),
             `Tiempo de CPU, h` = rm_(cpu_h), `RAM pico, GB` = rm_(rss_gb), .groups = "drop") %>% rename(Herramienta = tool),
           "tabla_recursos")
} else message("⚠ Sin *.time.txt todavía: tabla_recursos no generada (relanzar tras la medición).")
