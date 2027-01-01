# 05_gantt.R - Diagrama de Gantt del plan de trabajo (figura de Planificación).
# Entradas (versionadas): data/plan_gantt.tsv (tareas, fases y fechas) y data/plan_hitos.tsv (PEC y defensa,
# fechas de la tabla de hitos de la memoria). Salida: results/memoria/figuras/fig_gantt.{png,pdf}
# Ejecutar desde la RAÍZ del repo:  Rscript scripts/memoria/05_gantt.R
source("scripts/memoria/00_comun.R")
suppressPackageStartupMessages(library(ggplot2))
plan  <- read_tsv("data/plan_gantt.tsv", show_col_types = FALSE) %>% mutate(inicio = as.Date(inicio), fin = as.Date(fin))
hitos <- read_tsv("data/plan_hitos.tsv", show_col_types = FALSE) %>% mutate(fecha = as.Date(fecha), hj = case_when(hito == "PEC 4" ~ 1.08, hito == "PEC 5" ~ -0.08, TRUE ~ 0.5))
plan <- plan %>% mutate(etiqueta = factor(etiqueta, levels = rev(etiqueta)))
pal_fase <- c("Fase 1" = "#1B365D", "Fase 2" = "#2F5F8F", "Fase 3" = "#5B7BA6", "Fase 4" = "#7F97BD", "Fase 5" = "#A9BCD8")
y_max <- nrow(plan) + 0.9
p <- ggplot(plan) +
  geom_segment(aes(x = inicio, xend = fin, y = etiqueta, yend = etiqueta, colour = fase), linewidth = 5.5) +
  geom_vline(data = hitos, aes(xintercept = fecha, linetype = tipo), colour = "#B03A2E", linewidth = 0.5, show.legend = FALSE) +
  geom_text(data = hitos, aes(x = fecha, y = y_max, label = paste0(hito, "\n", format(fecha, "%d/%m/%y")), hjust = hj),
            angle = 0, vjust = 0,  size = 2.9, colour = "#B03A2E", lineheight = 0.9, inherit.aes = FALSE) +
  scale_colour_manual(values = pal_fase, name = NULL) +
  scale_linetype_manual(values = c(pec = "dashed", defensa = "dotted")) +
  scale_x_date(date_breaks = "1 month", date_labels = "%b %Y", expand = expansion(mult = c(0.01, 0.03))) +
  coord_cartesian(ylim = c(0.5, y_max + 1.6), clip = "off") +
  labs(x = NULL, y = NULL) +
  theme_minimal(base_size = 10) +
  theme(panel.grid.minor = element_blank(), panel.grid.major.y = element_blank(),
        legend.position = "bottom", plot.margin = margin(14, 14, 6, 6))
guardar(p, "fig_gantt", w = 28.3, h = 16.3)
escribir(plan %>% mutate(etiqueta = as.character(etiqueta)), "tabla_gantt_fechas")
