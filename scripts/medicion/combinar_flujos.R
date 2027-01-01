# combinar_flujos.R
# Construye results/recursos/resumen_recursos_final.tsv: UNA fila por flujo de trabajo y muestra.
# Entrada: results/recursos/resumen_recursos.tsv (resumen_recursos.sh) y, opcionalmente,
#          results/recursos/star_desde_logs.tsv (tiempo y RAM de STAR recuperados de logs).
# Uso (raíz del repo): Rscript scripts/medicion/combinar_flujos.R
#
# Criterios de agregación:
#  - Etapas secuenciales (kallisto -> pizzly; parte 1 -> parte 2 de STAR-Fusion): reloj y CPU se SUMAN,
#    la RAM es el MÁXIMO, CPU% = (user+sys)/reloj.
#  - STAR | Arriba corren a la vez (tubería): reloj = el de la tubería (el de Arriba, que espera a STAR),
#    CPU = suma, RAM = SUMA de los máximos de ambos procesos (cota superior de la RAM simultánea).
#  - Si una muestra tiene medición completa (origen *_medido) se usa esa y no la parcial: no se cuenta dos veces.
#  - Disco: máximo de los picos registrados.
suppressPackageStartupMessages({ library(dplyr); library(readr); library(tidyr) })

dir <- "results/recursos"
base <- read_tsv(file.path(dir, "resumen_recursos.tsv"), show_col_types = FALSE, na = "NA")
star_f <- file.path(dir, "star_desde_logs.tsv")
star <- if (file.exists(star_f)) read_tsv(star_f, show_col_types = FALSE, na = "NA") else NULL
nz <- function(x) if (all(is.na(x))) NA_real_ else max(x, na.rm = TRUE)
sumna <- function(x) if (all(is.na(x))) NA_real_ else sum(x, na.rm = TRUE)

# Flujo secuencial: reloj y CPU se suman, RAM máxima
secuencial <- function(d, nombre, nota) {
  if (nrow(d) == 0) return(NULL)
  d %>% group_by(muestra) %>%
    summarise(wall_s = sumna(wall_s), user_s = sumna(user_s), sys_s = sumna(sys_s),
              rss_max_gb = nz(rss_max_gb), disco_pico_gb = nz(disco_pico_gb), .groups = "drop") %>%
    transmute(flujo = nombre, muestra, wall_s, user_s, sys_s,
              cpu_pct = round(100 * (user_s + sys_s) / wall_s), rss_max_gb, disco_pico_gb,
              medicion = "completa", nota = nota)
}

jaffa <- base %>% filter(etapa == "jaffa") %>%
  transmute(flujo = "JAFFA (direct)", muestra, wall_s, user_s, sys_s, cpu_pct, rss_max_gb, disco_pico_gb,
            medicion = "completa", nota = "")

pizzly <- secuencial(filter(base, origen == "pizzly_medido", etapa %in% c("kallisto", "pizzly")),
                     "Pizzly (kallisto + pizzly)", "kallisto y pizzly en secuencia; local (WSL2)")

sf <- secuencial(filter(base, origen == "starfusion_medido", grepl("starfusion", etapa)),
                 "STAR-Fusion",
                 "Ejecución en dos partes (parte 1 falló por librería CTAT incompleta; parte 2 reanudada desde checkpoints); reloj sin el tiempo entre partes")

# Arriba: tubería STAR | Arriba
arr_full <- base %>% filter(origen == "arriba_medido", etapa %in% c("star", "arriba")) %>%
  group_by(muestra) %>%
  filter(all(c("star", "arriba") %in% etapa)) %>%
  summarise(wall_s = wall_s[etapa == "arriba"], user_s = sumna(user_s), sys_s = sumna(sys_s),
            rss_max_gb = sumna(rss_max_gb), disco_pico_gb = nz(disco_pico_gb), .groups = "drop") %>%
  transmute(flujo = "Arriba (STAR | Arriba)", muestra, wall_s, user_s, sys_s,
            cpu_pct = round(100 * (user_s + sys_s) / wall_s), rss_max_gb, disco_pico_gb,
            medicion = "completa",
            nota = "RAM = suma de los máximos de STAR y Arriba (cota superior de la RAM simultánea)")

arr_parc <- if (!is.null(star)) {
  base %>% filter(origen == "arriba", etapa == "arriba", !(muestra %in% arr_full$muestra)) %>%
    left_join(select(star, muestra, rss_star = rss_max_gb), by = "muestra") %>%
    transmute(flujo = "Arriba (STAR | Arriba)", muestra, wall_s,
              user_s = NA_real_, sys_s = NA_real_, cpu_pct = NA_real_,
              rss_max_gb = rss_max_gb + rss_star, disco_pico_gb = NA_real_,
              medicion = "parcial",
              nota = "Tiempo y RAM (suma de los máximos de STAR y Arriba) desde logs; CPU y disco no disponibles")
} else NULL

final <- bind_rows(arr_full, arr_parc, sf, pizzly, jaffa) %>% arrange(flujo, muestra)
write_tsv(final, file.path(dir, "resumen_recursos_final.tsv"), na = "NA")
message("✔ ", file.path(dir, "resumen_recursos_final.tsv"), " (", nrow(final), " filas)")
