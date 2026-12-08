#!/usr/bin/env Rscript

cat("==================================================================\n")
cat("📊 EVALUACIÓN BENCHMARK THP-1 (SRR8616091) - SCRIPT ROBUSTO\n")
cat("==================================================================\n\n")

results_dir <- path.expand("~/TFM/results")
all_files <- list.files(results_dir, recursive = TRUE, full.names = TRUE)

# Excluir el archivo de resumen propio si existe
all_files <- all_files[!grepl("benchmark_summary", all_files)]

# Función para evaluar cada herramienta mediante lectura directa de texto
analyze_tool_file <- function(tool_name, file_path) {
  if (is.null(file_path) || length(file_path) == 0 || is.na(file_path) || !file.exists(file_path)) {
    cat(sprintf("⚠️ [%s] Archivo no encontrado en ~/TFM/results/\n", tool_name))
    return(NULL)
  }
  
  lines <- readLines(file_path, warn = FALSE)
  lines <- lines[nchar(trimws(lines)) > 0] # Eliminar líneas vacías
  
  if (length(lines) <= 1) {
    total_calls <- 0
    tp_found <- FALSE
  } else {
    total_calls <- length(lines) - 1 # Descontar cabecera
    
    # Evaluar si alguna línea de predicción contiene KMT2A/MLL y MLLT3/AF9
    data_lines <- lines[-1]
    data_lines_u <- toupper(data_lines)
    
    has_kmt2a <- grepl("KMT2A", data_lines_u) | grepl("MLL", data_lines_u) | grepl("ENSG00000118058", data_lines_u)
    has_mllt3 <- grepl("MLLT3", data_lines_u) | grepl("AF9", data_lines_u) | grepl("ENSG00000171843", data_lines_u)
    
    tp_found <- any(has_kmt2a & has_mllt3)
  }
  
  tp <- if (tp_found) 1 else 0
  fp <- total_calls - tp
  tpr <- tp / 1 # 1 fusión driver esperada en THP-1 (KMT2A::MLLT3)
  ppv <- if (total_calls > 0) tp / total_calls else 0
  f1 <- if ((ppv + tpr) > 0) 2 * (ppv * tpr) / (ppv + tpr) else 0
  
  cat(sprintf("✅ [%s] Detectado: %s (%d llamadas | TP: %d)\n", tool_name, basename(file_path), total_calls, tp))
  
  data.frame(
    Tool = tool_name,
    Total_Calls = total_calls,
    TP = tp,
    FP = fp,
    TPR_pct = round(tpr * 100, 2),
    PPV_pct = round(ppv * 100, 2),
    F1 = round(f1, 4),
    stringsAsFactors = FALSE
  )
}

# Identificar archivos por palabras clave en la carpeta ~/TFM/results/
sf_file   <- all_files[grep("star-fusion|abridged", all_files, ignore.case = TRUE)][1]
arr_file  <- all_files[grep("arriba", all_files, ignore.case = TRUE)][1]
pizz_file <- all_files[grep("pizzly", all_files, ignore.case = TRUE)][1]
jaf_file  <- all_files[grep("jaffa", all_files, ignore.case = TRUE)][1]

results <- list(
  analyze_tool_file("STAR-Fusion", sf_file),
  analyze_tool_file("Arriba", arr_file),
  analyze_tool_file("Pizzly", pizz_file),
  analyze_tool_file("JAFFA", jaf_file)
)

results <- results[!sapply(results, is.null)]

if (length(results) > 0) {
  df_res <- do.call(rbind, results)
  cat("\n📋 TABLA RESUMEN DEFINITIVA DE MÉTRICAS EN THP-1:\n\n")
  print(df_res, row.names = FALSE)
  
  out_path <- file.path(results_dir, "benchmark_summary_THP1.tsv")
  write.table(df_res, out_path, sep="\t", quote=FALSE, row.names=FALSE)
  cat(sprintf("\n✅ Matriz guardada en: '%s'\n", out_path))
} else {
  cat("\n❌ No se encontraron archivos de resultados en ~/TFM/results/\n")
}
