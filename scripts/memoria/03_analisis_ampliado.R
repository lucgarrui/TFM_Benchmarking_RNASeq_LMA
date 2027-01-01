# 03_analisis_ampliado.R - Análisis adicionales para el capítulo de Resultados (sin ejecuciones nuevas).
#   A. Curva precisión-sensibilidad según el soporte mínimo (9 muestras)
#   B. Posición (ranking) del driver según el soporte y top-1/top-5/top-10
#   C. Soporte del driver por muestra y herramienta
#   D. Llamadas no driver por muestra
#   E. Consenso entre herramientas (≥2, ≥3, 4) con y sin filtro de soporte
#   F. Sensibilidad con IC 95 % exacto (Clopper-Pearson) y tabla resumen final
# Uso (desde la raíz del repo, tras 01_tablas.R):  Rscript scripts/memoria/03_analisis_ampliado.R
source("scripts/memoria/00_comun.R")
d <- cargar_llamadas(); llam <- d$llamadas; estado <- d$estado
n_driver <- sum(!is.na(panel$par))   # líneas que portan driver (8)

# ---- A. Curva PR por umbral de soporte (se agregan las 9 muestras) -------------------------------
umbrales <- c(0, 1, 2, 3, 5, 10, 20, 50, 100, 200)
pr <- map_dfr(umbrales, function(u) {
  metricas_muestra(llam, estado, u) %>% metricas_agregadas("FP_a") %>% mutate(umbral = u)
}) %>% mutate(tool = factor(tool, HERRAMIENTAS))
escribir(pr %>% transmute(Herramienta = tool, `Soporte mínimo` = umbral, Llamadas = fmt_int(llamadas), TP, FN,
                          FP = fmt_int(FP), Sensibilidad = fmt(sensibilidad), Precisión = fmt(precision, 4),
                          `F1-Score` = fmt(F1, 4)) %>% arrange(Herramienta, `Soporte mínimo`), "tabla_umbral_global")
pr_plot <- pr %>% filter(!is.na(precision))
pA <- ggplot(pr_plot, aes(sensibilidad, precision, colour = tool)) +
  geom_path(linewidth = .6) + geom_point(size = 2) +
  geom_text(data = pr_plot %>% filter(umbral %in% c(0, 10, 50)), aes(label = umbral), vjust = -1.1, hjust = -.3, size = 2.8, show.legend = FALSE) +
  scale_y_log10(labels = function(x) fmt(x, 3)) + scale_x_continuous(limits = c(0, 1)) +
  scale_colour_manual(values = PAL, name = NULL) +
  labs(x = "Sensibilidad (driver detectadas / 8)", y = "Precisión (escala log)",
       caption = "Cada punto es un soporte mínimo; se rotulan 0, 10 y 50. FP = toda llamada distinta del driver esperado.") + tema_tfm
guardar(pA, "fig_curva_PR_soporte", 16, 10)

# ---- B. Ranking del driver dentro de cada muestra (1 = mayor soporte) -----------------------------
rk <- llam %>% group_by(tool, sample) %>% mutate(rango = min_rank(desc(support_total)), n_llamadas = n()) %>% ungroup() %>%
  inner_join(panel %>% select(sample = srr, linea, par_esp = par), by = "sample") %>% filter(par == par_esp) %>%
  group_by(tool, sample, linea, n_llamadas) %>% summarise(rango = min(rango), soporte = max(support_total), .groups = "drop")
rk_all <- expand_grid(tool = HERRAMIENTAS, panel %>% filter(!is.na(par)) %>% select(sample = srr, linea)) %>%
  left_join(rk, by = c("tool", "sample", "linea"))
escribir(rk_all %>% transmute(Herramienta = tool, Línea = linea, Llamadas = n_llamadas, `Posición del driver` = rango,
                              Soporte = soporte), "ranking_driver_por_muestra")
res_rk <- rk_all %>% group_by(tool) %>% summarise(`Top-1` = sum(rango <= 1, na.rm = TRUE), `Top-5` = sum(rango <= 5, na.rm = TRUE),
  `Top-10` = sum(rango <= 10, na.rm = TRUE), `No detectada` = sum(is.na(rango)),
  `Posición mediana` = ifelse(all(is.na(rango)), NA, median(rango, na.rm = TRUE)), .groups = "drop") %>% rename(Herramienta = tool)
escribir(res_rk %>% mutate(across(where(is.numeric) & !matches("mediana"), as.integer)), "tabla_ranking_driver")
pB <- rk_all %>% mutate(tool = factor(tool, HERRAMIENTAS), linea = factor(linea, rev(panel$linea))) %>%
  ggplot(aes(rango, linea, colour = tool)) + geom_point(size = 2.6, alpha = .9, na.rm = TRUE, position = position_jitter(height = .2, width = 0, seed = 1)) +
  scale_x_log10(breaks = c(1, 3, 10, 30, 100, 300, 1000)) + scale_colour_manual(values = PAL, name = NULL) +
  labs(x = "Posición del driver al ordenar por soporte (1 = primera; escala log)", y = NULL,
       caption = "Un punto ausente significa driver no detectada (FN).") + tema_tfm
guardar(pB, "fig_ranking_driver", 16, 9)

# ---- C. Soporte del driver por muestra y herramienta -----------------------------------------------
sop <- rk_all %>% transmute(Línea = linea, tool, s = ifelse(is.na(soporte), "—", fmt_int(soporte))) %>%
  pivot_wider(names_from = tool, values_from = s) %>% select(Línea, all_of(HERRAMIENTAS))
escribir(sop, "tabla_soporte_driver")
pC <- rk_all %>% mutate(tool = factor(tool, HERRAMIENTAS), linea = factor(linea, rev(panel$linea))) %>%
  ggplot(aes(tool, linea, fill = soporte)) + geom_tile(colour = "white", linewidth = 1) +
  geom_text(aes(label = ifelse(is.na(soporte), "FN", fmt_int(soporte))), size = 3) +
  scale_fill_gradient(low = "#DCE9F5", high = "#0072B2", trans = "log10", na.value = "#E8B9A0", name = "Soporte (log)") +
  scale_x_discrete(position = "top") + labs(x = NULL, y = NULL) + tema_tfm + theme(panel.grid = element_blank())
guardar(pC, "fig_soporte_driver", 14, 9)

# ---- D. Llamadas no driver por muestra ---------------------------------------------------------------
m <- metricas_muestra(llam, estado)
nd <- m %>% transmute(Línea = linea, tool, n = FP_a) %>% pivot_wider(names_from = tool, values_from = n) %>% select(Línea, all_of(HERRAMIENTAS))
escribir(nd %>% bind_rows(summarise(., Línea = "Mediana", across(-Línea, median))), "tabla_llamadas_no_driver")

# ---- E. Consenso ------------------------------------------------------------------------------------------
consenso <- function(s_min) {
  u <- llam %>% filter(support_total >= s_min) %>% distinct(sample, tool, par)
  k <- u %>% count(sample, par, name = "k")
  map_dfr(1:4, function(ke) {
    sel <- k %>% filter(k >= ke)
    exp <- panel %>% filter(!is.na(par)) %>% select(sample = srr, par)
    tp <- inner_join(sel, exp, by = c("sample", "par")) %>% nrow()
    fp <- nrow(sel) - tp
    tibble(`Soporte mínimo` = s_min, Regla = ifelse(ke == 1, "Unión (≥ 1)", ifelse(ke == 4, "Las 4", paste0("≥ ", ke))),
           Llamadas = nrow(sel), TP = tp, FN = nrow(exp) - tp, FP = fp)
  })
}
cons <- bind_rows(consenso(0), consenso(3)) %>%
  mutate(sensibilidad = TP / (TP + FN), precision = ifelse(TP + FP > 0, TP / (TP + FP), NA),
         F1 = ifelse(TP > 0, 2 * precision * sensibilidad / (precision + sensibilidad), NA))
escribir(cons %>% transmute(`Soporte mínimo`, Regla, Llamadas = fmt_int(Llamadas), TP, FN, FP = fmt_int(FP),
                            Sensibilidad = fmt(sensibilidad), Precisión = fmt(precision, 4), `F1-Score` = fmt(F1, 4)),
         "tabla_consenso")

# ---- F. Sensibilidad con IC exacto y resumen final ------------------------------------------------------------
agg <- metricas_agregadas(m, "FP_a"); aggb <- metricas_agregadas(m, "FP_b")
ic <- map_dfr(seq_len(nrow(agg)), function(i) {
  b <- binom.test(agg$TP[i], agg$TP[i] + agg$FN[i])$conf.int
  tibble(tool = agg$tool[i], ic_lo = b[1], ic_hi = b[2])
})
sens_ic <- agg %>% left_join(ic, by = "tool") %>%
  transmute(Herramienta = tool, `TP/(TP+FN)` = paste0(TP, "/", TP + FN), Sensibilidad = fmt(sensibilidad),
            `IC 95 % exacto` = paste0("[", fmt(ic_lo), "; ", fmt(ic_hi), "]"))
escribir(sens_ic, "tabla_sensibilidad_IC")

f_rec <- file.path(DIR_TABLAS, "recursos_por_muestra.tsv")
rec <- if (file.exists(f_rec)) read_tsv(f_rec, show_col_types = FALSE) %>% filter(sample == "SRR8616091") %>%
  transmute(tool, wall = wall_h, cpu = cpu_h, rss = rss_gb, disco = disco_gb) else tibble(tool = character())
med_llam <- m %>% group_by(tool) %>% summarise(llam_med = median(llamadas), .groups = "drop")
resumen <- agg %>% left_join(med_llam, by = "tool") %>% left_join(aggb %>% select(tool, FP_driver = FP), by = "tool") %>% left_join(rec, by = "tool") %>%
  transmute(Herramienta = tool, Sensibilidad = fmt(sensibilidad), `Precisión (a)` = fmt(precision, 4), `F1 (a)` = fmt(F1, 4),
            `FP nivel driver (b)` = FP_driver, `Llamadas por muestra (mediana)` = fmt_int(llam_med),
            `Reloj THP-1 (h)` = fmt(wall, 2), `CPU THP-1 (h)` = fmt(cpu, 1), `RAM pico THP-1 (GiB)` = fmt(rss, 1), `Disco pico THP-1 (GiB)` = fmt(disco, 1))
escribir(resumen, "tabla_resumen_final")

# ---- G. Usabilidad cualitativa (fichero versionado editable: data/usabilidad_herramientas.tsv) -----------------
f_us <- "data/usabilidad_herramientas.tsv"
if (file.exists(f_us)) { escribir(read_tsv(f_us, show_col_types = FALSE), "tabla_usabilidad") } else
  message("⚠ Falta ", f_us, " (tabla cualitativa de usabilidad no generada).")
message("Análisis ampliado generado en ", DIR_TABLAS, " y ", DIR_FIGS)
