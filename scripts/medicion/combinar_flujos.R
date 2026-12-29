# combinar_flujos.R
# Une resumen_recursos.tsv y star_desde_logs.tsv en una tabla por flujo de trabajo.
# Uso (raíz del repo): Rscript scripts/medicion/combinar_flujos.R
suppressPackageStartupMessages({ library(dplyr); library(readr) })

dir <- "results/recursos"
base <- read_tsv(file.path(dir, "resumen_recursos.tsv"), show_col_types = FALSE, na = "NA")
star_f <- file.path(dir, "star_desde_logs.tsv")
star <- if (file.exists(star_f)) read_tsv(star_f, show_col_types = FALSE, na = "NA") else NULL

arriba <- base %>% filter(etapa == "arriba")
if (!is.null(star) && nrow(arriba) > 0) {
  flujo <- arriba %>%
    left_join(select(star, muestra, wall_star = wall_s, rss_star = rss_max_gb), by = "muestra") %>%
    transmute(flujo = "Arriba (STAR | Arriba)", muestra,
              wall_s,                                   # la tubería termina cuando termina Arriba
              user_s = NA_real_, sys_s = NA_real_, cpu_pct = NA_real_,
              rss_max_gb = pmax(rss_max_gb, rss_star, na.rm = TRUE),
              disco_pico_gb = NA_real_,
              nota = "CPU y disco de STAR no disponibles (time -v perdido); tiempo y RAM desde logs")
} else flujo <- NULL

otros <- base %>% filter(etapa != "arriba") %>%
  transmute(flujo = case_when(etapa == "jaffa" ~ "JAFFA (direct)",
                              etapa %in% c("kallisto", "pizzly") ~ paste0("Pizzly: ", etapa),
                              etapa == "starfusion" ~ "STAR-Fusion",
                              TRUE ~ etapa),
            muestra, wall_s, user_s, sys_s, cpu_pct, rss_max_gb, disco_pico_gb, nota = "")

final <- bind_rows(flujo, otros) %>% arrange(flujo, muestra)
write_tsv(final, file.path(dir, "resumen_recursos_final.tsv"), na = "NA")
message("✔ ", file.path(dir, "resumen_recursos_final.tsv"), " (", nrow(final), " filas)")
