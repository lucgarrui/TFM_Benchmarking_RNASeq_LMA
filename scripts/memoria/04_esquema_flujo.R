# 04_esquema_flujo.R - Esquema del flujo de trabajo del benchmarking (figura de Materiales y métodos).
# Uso (desde la raíz del repo):  Rscript scripts/memoria/04_esquema_flujo.R
source("scripts/memoria/00_comun.R")
cajas <- tribble(
  ~id, ~x,   ~y,  ~w,  ~h,  ~txt,                                                   ~grupo,
  1,   1.3,  4.4, 2.3, 1.2, "Selección y\ndescarga (SRA\nPRJNA523380)",              "datos",
  2,   4.3,  4.4, 2.3, 1.2, "Control de\ncalidad\n(FastQC, MultiQC)",               "datos",
  3,   7.6,  6.6, 2.4, 0.8, "STAR-Fusion",                                           "herr",
  4,   7.6,  5.4, 2.4, 0.8, "Arriba (STAR)",                                         "herr",
  5,   7.6,  4.2, 2.4, 0.8, "Pizzly (kallisto)",                                     "herr",
  6,   7.6,  3.0, 2.4, 0.8, "JAFFA (direct)",                                        "herr",
  7,  10.9,  4.8, 2.4, 1.2, "Armonización\n(tabla común,\nHGNC)",                    "eval",
  8,  10.9,  2.6, 2.4, 1.2, "True set\n(Tamura et al.,\n2026)",                     "datos",
  9,  14.2,  3.7, 2.4, 1.2, "Cruce y métricas\n(TP, FN, FP;\nS, P, F1)",            "eval",
  10, 14.2,  1.5, 2.4, 1.2, "Recursos por\nherramienta\n(CPU, RAM, disco)",                           "eval")
cajas <- cajas %>% mutate(xmin = x - w / 2, xmax = x + w / 2, ymin = y - h / 2, ymax = y + h / 2)
fl <- tribble(~de, ~a, ~tipo,
  1, 2, "flujo", 2, 3, "flujo", 2, 4, "flujo", 2, 5, "flujo", 2, 6, "flujo",
  3, 7, "flujo", 4, 7, "flujo", 5, 7, "flujo", 6, 7, "flujo",
  7, 9, "flujo", 8, 9, "flujo", 10, 9, "rec")
pos <- cajas %>% select(id, x, y, xmin, xmax, ymin, ymax)
seg <- fl %>% left_join(pos, by = c("de" = "id")) %>% left_join(pos, by = c("a" = "id"), suffix = c("1", "2")) %>%
  transmute(tipo, x1 = ifelse(de == 10, x1, xmax1), y1 = ifelse(de == 10, ymax1, y1),
            x2 = ifelse(de == 10, x2, xmin2), y2 = ifelse(de == 10, ymin2, y2))
cols <- c(datos = "#DCE9F5", herr = "#FBE8C4", eval = "#D8EFE6")
p <- ggplot() +
  geom_segment(data = seg, aes(x = x1, y = y1, xend = x2, yend = y2, linetype = tipo), colour = "grey35",
               arrow = arrow(length = unit(.15, "cm"), type = "closed"), linewidth = .4, show.legend = FALSE) +
  geom_rect(data = cajas, aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax, fill = grupo), colour = "grey30", linewidth = .4) +
  geom_text(data = cajas, aes(x = x, y = y, label = txt), size = 2.7, lineheight = .95) +
  scale_fill_manual(values = cols, guide = "none") + scale_linetype_manual(values = c(flujo = "solid", rec = "dashed")) +
  coord_cartesian(xlim = c(-.1, 15.5), ylim = c(.6, 7.4)) + theme_void()
guardar(p, "fig_esquema_flujo", 18, 9)
message("✔ fig_esquema_flujo")
