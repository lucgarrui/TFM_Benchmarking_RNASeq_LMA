# 02_figuras.R - Figuras de resultados de la memoria (PNG 300 dpi + PDF).
# Uso (desde la raíz del repo, tras 01_tablas.R):  Rscript scripts/memoria/02_figuras.R
# Requiere: ggplot2, UpSetR (install.packages("UpSetR"))
source("scripts/memoria/00_comun.R")
d <- cargar_llamadas(); llam <- d$llamadas; estado <- d$estado
m <- metricas_muestra(llam, estado)
orden <- panel$linea

# --- Fig. A: sensibilidad, precisión y F1 por herramienta (definición a) -------------------------
a <- metricas_agregadas(m, "FP_a") %>%
  select(tool, `Sensibilidad` = sensibilidad, `Precisión` = precision, `F1-Score` = F1) %>%
  pivot_longer(-tool, names_to = "metrica", values_to = "valor") %>%
  mutate(metrica = factor(metrica, unique(metrica)), tool = factor(tool, HERRAMIENTAS))
pA <- ggplot(a, aes(tool, valor, fill = tool)) + geom_col(width = .7) +
  geom_text(aes(label = fmt(valor, 4)), vjust = -.4, size = 3) +
  facet_wrap(~metrica, scales = "free_y") + scale_fill_manual(values = PAL, guide = "none") +
  scale_y_continuous(expand = expansion(mult = c(0, .15))) +
  labs(x = NULL, y = NULL) + tema_tfm + theme(axis.text.x = element_text(angle = 30, hjust = 1))
guardar(pA, "fig_metricas_herramienta", 18, 8)

# --- Fig. B: mapa de detección del driver por línea y herramienta ------------------------------
h <- expand_grid(tool = HERRAMIENTAS, srr = panel$srr) %>%
  left_join(estado %>% rename(srr = sample), by = c("tool", "srr")) %>%
  left_join(m %>% select(tool, srr = sample, TP, FN, llamadas), by = c("tool", "srr")) %>%
  left_join(panel %>% select(srr, linea, par), by = "srr") %>%
  mutate(estado = case_when(!ejecutada ~ "Sin ejecutar", is.na(par) & llamadas == 0 ~ "Control sin llamadas",
                            is.na(par) ~ "Control con llamadas", TP == 1 ~ "Detectada (TP)", TRUE ~ "No detectada (FN)"),
         linea = factor(linea, rev(orden)), tool = factor(tool, HERRAMIENTAS))
cols <- c("Detectada (TP)" = "#009E73", "No detectada (FN)" = "#D55E00", "Sin ejecutar" = "grey85",
          "Control sin llamadas" = "#56B4E9", "Control con llamadas" = "#F0E442")
pB <- ggplot(h, aes(tool, linea, fill = estado)) + geom_tile(colour = "white", linewidth = 1) +
  geom_text(aes(label = ifelse(is.na(llamadas), "", fmt_int(llamadas))), size = 3) +
  scale_fill_manual(values = cols, name = NULL, guide = guide_legend(nrow = 2)) + scale_x_discrete(position = "top") +
  labs(x = NULL, y = NULL, caption = "Número en cada celda: llamadas totales de la muestra") +
  tema_tfm + theme(panel.grid = element_blank())
guardar(pB, "fig_deteccion_driver", 14, 10)

# --- Fig. C: llamadas totales por muestra (escala log) ------------------------------------------
pC <- m %>% mutate(linea = factor(linea, orden), tool = factor(tool, HERRAMIENTAS)) %>%
  ggplot(aes(linea, llamadas + 1, fill = tool)) + geom_col(position = position_dodge2(preserve = "single")) +
  scale_y_log10(labels = function(x) fmt_int(x - 1)) + scale_fill_manual(values = PAL, name = NULL) +
  labs(x = NULL, y = "Llamadas totales (escala log)") + tema_tfm + theme(axis.text.x = element_text(angle = 30, hjust = 1))
guardar(pC, "fig_llamadas_por_muestra", 18, 9)

# --- Fig. D: efecto del umbral de soporte en THP-1 -------------------------------------------------
f_thp <- file.path(DIR_TABLAS, "umbral_THP1_numerico.tsv")
if (file.exists(f_thp)) {
  th <- read_tsv(f_thp, show_col_types = FALSE) %>% mutate(Herramienta = factor(Herramienta, HERRAMIENTAS))
  pD1 <- ggplot(th, aes(factor(umbral), Llamadas + 1, colour = Herramienta, group = Herramienta)) + geom_line() + geom_point(size = 2) +
    scale_y_log10(labels = function(x) fmt_int(x - 1)) + scale_colour_manual(values = PAL, name = NULL) +
    labs(x = "Soporte mínimo (lecturas)", y = "Llamadas (escala log)") + tema_tfm
  pD2 <- ggplot(th, aes(factor(umbral), precision, colour = Herramienta, group = Herramienta)) + geom_line() + geom_point(size = 2) +
    scale_y_log10() + scale_colour_manual(values = PAL, name = NULL) +
    labs(x = "Soporte mínimo (lecturas)", y = "Precisión (escala log)") + tema_tfm
  guardar(pD1, "fig_umbral_THP1_llamadas", 10, 8); guardar(pD2, "fig_umbral_THP1_precision", 10, 8)
}

# --- Fig. E: UpSet de concordancia (elemento = muestra + par de genes sin orden) ---------------------
# Pizzly sin filtrar (decenas de miles) domina el gráfico: se filtra por soporte mínimo (ajustable).
SOPORTE_UPSET <- 3
if (requireNamespace("UpSetR", quietly = TRUE)) {
  l <- llam %>% filter(support_total >= SOPORTE_UPSET) %>% mutate(el = paste(sample, par))
  listas <- lapply(split(l$el, l$tool), unique)
  listas <- listas[intersect(HERRAMIENTAS, names(listas))]
  if (length(listas) >= 2) {
    for (ext in c("png", "pdf")) {
      f <- file.path(DIR_FIGS, paste0("fig_upset.", ext))
      if (ext == "png") png(f, width = 18, height = 11, units = "cm", res = 300) else pdf(f, width = 18/2.54, height = 11/2.54)
      print(UpSetR::upset(UpSetR::fromList(listas), nsets = length(listas), order.by = "freq",
                          mainbar.y.label = "Llamadas compartidas", sets.x.label = "Llamadas por herramienta",
                          text.scale = 1.1))
      dev.off()
    }
    message("✔ fig_upset (soporte ≥ ", SOPORTE_UPSET, ")")
  }
} else message("⚠ Instala UpSetR para la figura de concordancia: install.packages('UpSetR')")

# --- Fig. F: recursos en THP-1 (única muestra medida en las cuatro herramientas) ---------------------------------------
f_rec <- file.path(DIR_TABLAS, "recursos_por_muestra.tsv")
if (file.exists(f_rec)) {
  r <- read_tsv(f_rec, show_col_types = FALSE) %>% filter(sample == "SRR8616091") %>%
    transmute(tool, `Reloj (h)` = wall_h, `CPU (h)` = cpu_h, `RAM pico (GiB)` = rss_gb, `Disco pico (GiB)` = disco_gb) %>%
    pivot_longer(-tool, names_to = "m", values_to = "v") %>% filter(!is.na(v)) %>%
    mutate(tool = factor(tool, HERRAMIENTAS), m = factor(m, c("Reloj (h)", "CPU (h)", "RAM pico (GiB)", "Disco pico (GiB)")))
  pF <- ggplot(r, aes(tool, v, fill = tool)) + geom_col(width = .7) + geom_text(aes(label = fmt(v, 1)), vjust = -.4, size = 3) +
    facet_wrap(~m, scales = "free_y", nrow = 1) + scale_fill_manual(values = PAL, guide = "none") +
    scale_y_continuous(expand = expansion(mult = c(0, .15))) + labs(x = NULL, y = NULL) + tema_tfm +
    theme(axis.text.x = element_text(angle = 35, hjust = 1))
  guardar(pF, "fig_recursos", 18, 8)
}
message("Figuras en ", DIR_FIGS)
