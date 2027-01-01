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
    left_join(m %>% filter(tool == t) %>% select(sample, llamadas, TP, FN, soporte_driver, soporte_txt), by = "sample") %>%
    mutate(`Llamadas totales` = ifelse(is.na(llamadas), "[SIN EJECUTAR]", fmt_int(llamadas)),
           `Driver detectada` = case_when(is.na(llamadas) ~ "[SIN EJECUTAR]",
                                          `Fusión driver esperada` == "—" ~ ifelse(llamadas >= 0, "0 driver (control)", ""),
                                          TP == 1 ~ "Sí", TRUE ~ "No (FN)"),
           `Soporte driver (pares / lecturas / total)` = ifelse(is.na(soporte_driver), "—", soporte_txt)) %>%
    select(Línea, `Fusión driver esperada`, `Llamadas totales`, `Driver detectada`, `Soporte driver (pares / lecturas / total)`)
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

# --- Recursos: results/recursos/resumen_recursos_final.tsv (una fila por flujo y muestra; ver docs/log_medicion.md)
# Columnas: flujo, muestra, wall_s, user_s, sys_s, cpu_pct, rss_max_gb (GiB), disco_pico_gb (GiB), medicion (completa/parcial), nota.
# THP-1 (SRR8616091) es la única muestra con medición completa en las cuatro herramientas; JAFFA está completa en las 9.
# Arriba = STAR | Arriba (RAM = suma de los máximos, cota superior). STAR-Fusion = dos tramos (reloj sin el intervalo entre ellos).
f_rec <- "results/recursos/resumen_recursos_final.tsv"
if (file.exists(f_rec)) {
  ENTORNO <- c("STAR-Fusion" = "Clúster HPC", "Arriba" = "Clúster HPC", "Pizzly" = "Local WSL2", "JAFFA" = "Clúster HPC")
  rec <- read_tsv(f_rec, show_col_types = FALSE, na = c("NA", "")) %>%
    mutate(tool = str_extract(flujo, "^(STAR-Fusion|Arriba|Pizzly|JAFFA)")) %>%
    group_by(tool, sample = muestra) %>%
    summarise(wall_h = sum(wall_s) / 3600, cpu_h = ifelse(all(is.na(user_s)), NA_real_, sum(user_s + sys_s) / 3600),
              cpu_pct = first(cpu_pct), rss_gb = max(rss_max_gb), disco_gb = ifelse(all(is.na(disco_pico_gb)), NA_real_, max(disco_pico_gb)),
              medicion = first(medicion), .groups = "drop")
  escribir(rec, "recursos_por_muestra")
  thp <- rec %>% filter(sample == "SRR8616091") %>% mutate(tool = factor(tool, HERRAMIENTAS)) %>% arrange(tool)
  escribir(thp %>% transmute(Herramienta = tool, Entorno = ENTORNO[as.character(tool)], `Reloj (h)` = fmt(wall_h, 2), `CPU (h)` = fmt(cpu_h, 2),
                             `CPU (%)` = fmt_int(cpu_pct), `RAM pico (GiB)` = fmt(rss_gb, 1), `Disco pico (GiB)` = fmt(disco_gb, 1)), "tabla_recursos_THP1")
  rm_ <- function(x, d = 1) { x <- x[!is.na(x)]; if (!length(x)) "—" else if (length(x) == 1) fmt(x, d) else sprintf("%s (%s–%s)", fmt(median(x), d), fmt(min(x), d), fmt(max(x), d)) }
  escribir(rec %>% group_by(tool) %>% filter(n() > 1) %>%
             summarise(`Muestras (completas)` = paste0(n(), " (", sum(medicion == "completa"), ")"),
                       `Reloj (h)` = rm_(wall_h), `CPU (h), solo completas` = rm_(cpu_h), `RAM pico (GiB)` = rm_(rss_gb),
                       `Disco pico (GiB), solo completas` = rm_(disco_gb), .groups = "drop") %>% rename(Herramienta = tool),
           "tabla_recursos")
} else message("⚠ Falta ", f_rec, ": tabla_recursos no generada.")
