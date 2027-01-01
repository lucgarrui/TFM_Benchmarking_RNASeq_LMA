# 08_huella_carbono.R - Huella de carbono de la computación (método Green Algorithms).
# C (gCO2e) = t * (n_c * P_c * u_c + n_m * P_m) * PUE * CI * 0.001        [Lannelongue et al. 2021, ecuación 4]
# Aquí n_c * u_c * t = tiempo de CPU medido (user + sys), y n_m = memoria (GB).
# Entradas: results/memoria/tablas/recursos_por_muestra.tsv (lo crea 01_tablas.R) y data/parametros_huella.tsv.
# Salidas: tabla_huella_THP1.tsv, tabla_huella_panel.tsv, fig_huella_THP1.{png,pdf}
# Supuestos (declarados en la memoria): memoria = pico de RSS medido (cota inferior; escenario alternativo con toda la RAM del nodo);
# no se incluyen el almacenamiento, el equipamiento ni los reintentos (PSF = 1).
source("scripts/memoria/00_comun.R")
suppressPackageStartupMessages(library(ggplot2))
pr <- read_tsv("data/parametros_huella.tsv", show_col_types = FALSE)
par <- setNames(as.numeric(pr$valor), pr$parametro)
rec <- read_tsv(file.path(DIR_TABLAS, "recursos_por_muestra.tsv"), show_col_types = FALSE)
rec <- rec %>% mutate(
  local = tool == "Pizzly", PUE = ifelse(local, par["PUE_local"], par["PUE_cluster"]),
  RAM_disp = ifelse(local, par["RAM_local"], par["RAM_nodo_cluster"]))
# CPU no medida (Arriba en 8 muestras): se estima con el cociente CPU/reloj medido en THP-1 (ESTIMADO, se marca como tal)
ratio_cpu <- rec %>% filter(tool == "Arriba", !is.na(cpu_h)) %>% summarise(r = cpu_h / wall_h) %>% pull(r)
rec <- rec %>% mutate(
  origen = case_when(!is.na(cpu_h) ~ "medido", tool == "Arriba" ~ "CPU estimada", TRUE ~ "sin datos"),
  cpu_h_uso = ifelse(is.na(cpu_h) & tool == "Arriba", wall_h * ratio_cpu, cpu_h),
  P_core = ifelse(local, par["P_core_local"], par["P_core_cluster"]),
  E_cpu = cpu_h_uso * P_core / 1000 * PUE,
  E_mem = wall_h * rss_gb * par["P_mem"] / 1000 * PUE,
  E_mem_nodo = wall_h * RAM_disp * par["P_mem"] / 1000 * PUE,
  E_kWh = E_cpu + E_mem, gCO2e = E_kWh * par["CI"], gCO2e_nodo = (E_cpu + E_mem_nodo) * par["CI"], gCO2e_mundial = E_kWh * par["CI_mundial"])
gfmt <- function(x) ifelse(x < 1, "<1", fmt(x, 0))
thp1 <- rec %>% filter(sample == "SRR8616091") %>%
  transmute(Herramienta = tool, `Energía CPU (kWh)` = fmt(E_cpu, 3), `Energía memoria (kWh)` = fmt(E_mem, 3),
            `Energía total (kWh)` = fmt(E_kWh, 3), `gCO2e (memoria = RSS)` = gfmt(gCO2e),
            `gCO2e (memoria = RAM del nodo)` = gfmt(gCO2e_nodo), `gCO2e (CI mundial)` = gfmt(gCO2e_mundial))
escribir(thp1, "tabla_huella_THP1")
panel <- rec %>% group_by(tool) %>% summarise(
  `Muestras con datos` = sum(origen != "sin datos"),
  `de ellas, CPU medida` = sum(origen == "medido"),
  `Energía total (kWh)` = ifelse(all(origen == "sin datos"), NA_real_, sum(E_kWh, na.rm = TRUE)),
  `gCO2e total` = ifelse(all(origen == "sin datos"), NA_real_, sum(gCO2e, na.rm = TRUE)), .groups = "drop") %>%
  mutate(`Energía total (kWh)` = fmt(`Energía total (kWh)`, 2), `gCO2e total` = gfmt(`gCO2e total`),
         Nota = case_when(tool == "JAFFA" ~ "Medido en las 9 muestras",
                          tool == "Arriba" ~ "THP-1 medida; las otras 8 con CPU estimada a partir de THP-1",
                          TRUE ~ "Solo THP-1 medida; sin datos de las otras 8")) %>% rename(Herramienta = tool)
escribir(panel, "tabla_huella_panel")
p <- rec %>% filter(sample == "SRR8616091") %>% select(tool, E_cpu, E_mem) %>%
  pivot_longer(-tool, names_to = "comp", values_to = "kWh") %>%
  mutate(g = kWh * par["CI"], comp = recode(comp, E_cpu = "CPU", E_mem = "Memoria"),
         tool = factor(tool, levels = c("Pizzly", "Arriba", "STAR-Fusion", "JAFFA")))
f <- ggplot(p, aes(tool, g, fill = comp)) + geom_col(width = 0.65) +
  scale_fill_manual(values = c(CPU = "#0072B2", Memoria = "#E69F00"), name = NULL) +
  labs(x = NULL, y = expression(paste("Emisiones estimadas en THP-1 (g ", CO[2], "e)"))) + tema_tfm
guardar(f, "fig_huella_THP1", w = 14, h = 9)
