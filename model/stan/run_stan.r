library(rstan)
library(tidyverse)
library(rstudioapi)
library(bayesplot)
library(ggplot2)

# --- CONFIGURACIÓN INICIAL ---
script_dir <- dirname(rstudioapi::getActiveDocumentContext()$path)

output_dir <- file.path(script_dir, "..", "..", "data", "results", "bogota")
if (!dir.exists(output_dir)) {
  dir.create(output_dir)
}

options(mc.cores = parallel::detectCores())
rstan_options(auto_write = TRUE)

get_mode <- function(v) {
  d <- density(v)
  d$x[which.max(d$y)]
}

resultados_stan <- list()

# ==============================================================================
# BUCLE PRINCIPAL (ITERANDO LOS 12 MESES)
# ==============================================================================
for (m in 1:12) { # <--- AHORA ITERA DEL 1 AL 12
  
  # --- 1. CARGA DE DATOS ---
  archivo <- paste0("mes-", m, ".csv")
  path <- file.path(script_dir, "..", "..", "data", "transform", "bogota", archivo)

  if (!file.exists(path)) {
    message(paste("Archivo no encontrado, saltando mes:", m))
    next
  }

  df_mes <- read.csv(path)
  if (nrow(df_mes) < 5) {
    message(paste("⚠️ [Mes", m, "] Datos insuficientes (Filas:", nrow(df_mes), "). Saltando..."))
    next # Esto fuerza al bucle a ir a la siguiente iteración (m+1) inmediatamente
  }

  message(paste(">>> PROCESANDO MES:", m, "Con", nrow(df_mes), "filas."))
  
  # --- 2. PREPARACIÓN PARA STAN ---
  
  # Estaciones e Índices
  estaciones_factor <- as.factor(df_mes$estacion)
  estacion_ids_numericos <- as.numeric(estaciones_factor)
  dia_ids_numericos <- df_mes$fecha 
  
  # Matriz de Predictores
  cols_predictores <- c("precipitacion", "temperatura", "presion")
  matriz_X <- as.matrix(df_mes[, cols_predictores])

  data_list <- list(
    N = nrow(df_mes),
    K = length(unique(estacion_ids_numericos)),
    D = max(dia_ids_numericos), 
    P = length(cols_predictores),
    
    estacion_id = estacion_ids_numericos,
    dia_id = dia_ids_numericos,
    X = matriz_X,
    
    # Log-Transformación (log(y+1))
    log_pm10 = log(df_mes$pm10 + 1)
  )

  # --- 3. EJECUCIÓN DEL MODELO ---
  fit <- stan(
    file = file.path(script_dir, "model.stan"),
    data = data_list,
    chains = 4,
    cores = 4,
    iter = 4000,          
    warmup = 2000,        
    refresh = 1000,       # Menos ruido en consola
    control = list(
      adapt_delta = 0.95, 
      max_treedepth = 15
    )
  )

  # Guardamos el objeto fit en la lista (Cuidado con la RAM si son muy grandes)
  resultados_stan[[m]] <- fit
  
  # ============================================================================
  # 4. POST-PROCESAMIENTO (CALCULAR PREDICCIONES Y GRAFICAR)
  # ============================================================================
  
  # A. Extracción de muestras
  muestras <- rstan::extract(fit)
  
  # B. Recuperar parámetros
  alpha <- muestras$alpha
  beta  <- muestras$beta
  z_est <- muestras$z_estacion
  u_dia <- muestras$u_dia
  sigma_e <- muestras$sigma_e
  
  # C. Calcular la Media en Escala Log (mu_log)
  # ---------------------------------------------------------
  # Parte Fija:
  mu_fijo <- as.numeric(alpha) + (beta %*% t(matriz_X))
  
  # Parte Aleatoria:
  idx_est <- estacion_ids_numericos
  idx_dia <- dia_ids_numericos
  mu_random <- z_est[, idx_est] + u_dia[, idx_dia]
  
  mu_log <- mu_fijo + mu_random
  
  # D. Generar Distribución Predictiva y Transformar a Escala Real
  # ---------------------------------------------------------
  n_sims <- nrow(mu_log)
  n_obs  <- ncol(mu_log)
  y_rep_pm10 <- matrix(NA, nrow = n_sims, ncol = n_obs)
  
  # Simulamos ruido log-normal y revertimos transformación
  # Modelo: log(y+1) -> Inversa: exp(x) - 1
  for(i in 1:n_sims) {
    y_sim_log <- rnorm(n = n_obs, mean = mu_log[i, ], sd = sigma_e[i])
    y_rep_pm10[i, ] <- exp(y_sim_log) - 1
  }
  
  # Limpieza: Ceros negativos físicos
  y_rep_pm10[y_rep_pm10 < 0] <- 0
  
  # ============================================================================
  # 5. GUARDAR RESULTADOS (CSV)
  # ============================================================================
  
  # --- CÁLCULOS ESTADÍSTICOS ---
  message("Calculando estadísticos (Media, Mediana, Moda)...")
  
  # 1. Media
  pm10_media <- colMeans(y_rep_pm10)
  
  # 2. Mediana (Apply sobre las columnas usando la función median)
  pm10_mediana <- apply(y_rep_pm10, 2, median)
  
  # 3. Moda (Usando la función auxiliar que definiste arriba)
  # NOTA: Esto puede tardar unos segundos extra por la complejidad matemática
  pm10_moda <- apply(y_rep_pm10, 2, get_mode)
  
  # Intervalos de credibilidad
  pm10_low   <- apply(y_rep_pm10, 2, quantile, probs = 0.025)
  pm10_high  <- apply(y_rep_pm10, 2, quantile, probs = 0.975)
  
  # Crear dataframe final para exportar
  df_exportar <- df_mes %>%
    mutate(
      pred_media   = pm10_media,
      pred_mediana = pm10_mediana, # Nueva columna
      pred_moda    = pm10_moda,    # Nueva columna
      pred_min     = pm10_low,
      pred_max     = pm10_high,
      residual     = pm10 - pm10_media
    )
  
  nombre_csv <- paste0("resultados_mes_", m, ".csv")
  write.csv(df_exportar, file = file.path(output_dir, nombre_csv), row.names = FALSE)
  
  # ============================================================================
  # 6. GUARDAR GRÁFICA (PNG)
  # ============================================================================
  
  # Preparamos un dataframe pequeño para ggplot con los 3 estimadores
  df_estimators <- data.frame(
    Media = pm10_media,
    Mediana = pm10_mediana,
    Moda = pm10_moda
  )

  # Generar gráfica
  mi_grafica <- ppc_dens_overlay(df_mes$pm10, y_rep_pm10[1:100, ]) + 
    
    # --- AGREGAMOS LAS 3 LÍNEAS DE TENDENCIA ---
    # 1. Media (Rojo, Punteada)
    geom_density(data = df_estimators, aes(x = Media), 
                 color = "red", size = 1, linetype = "dashed") +
    
    # 2. Mediana (Verde, Sólida) - Suele ser el mejor estimador para PM10
    geom_density(data = df_estimators, aes(x = Mediana), 
                 color = "green4", size = 1) +
    
    # 3. Moda (Morado, Punteada fina) - El pico de probabilidad
    geom_density(data = df_estimators, aes(x = Moda), 
                 color = "purple", size = 1, linetype = "dotted") +
    
    # -------------------------------------------

    labs(title = paste("Ajuste del Modelo - Mes", m),
         subtitle = "Negro: Real | Rojo: Media | Verde: Mediana | Morado: Moda",
         x = "Concentración PM10 (µg/m³)", 
         y = "Densidad") +
    theme_minimal() +
    xlim(0, quantile(df_mes$pm10, 0.99))
  
  nombre_plot <- paste0("grafica_mes_", m, ".png")
  ggsave(
    filename = file.path(output_dir, nombre_plot), 
    plot = mi_grafica, 
    width = 10, height = 6, dpi = 300, bg = "white"
  )
  
  # Limpiar memoria (Opcional: Si te quedas sin RAM, descomenta la siguiente línea)
  # rm(y_rep_pm10, mu_log, mu_random, mu_fijo); gc()
  
  message(paste("--- Mes", m, "completado y guardado. ---"))

  # ============================================================================
  # 3.1 GUARDAR DIAGNÓSTICOS (Rhat y n_eff)
  # ============================================================================
  message("Extracting convergence diagnostics (Rhat, n_eff)...")
  
  # Extraemos el resumen estadístico que genera Stan
  # summary(fit)$summary devuelve una matriz con mean, se_mean, sd, ..., n_eff, Rhat
  resumen_stan <- summary(fit)$summary
  
  # Lo convertimos a Dataframe para poder guardarlo
  df_diagnostico <- as.data.frame(resumen_stan)
  
  # Los nombres de los parámetros (beta[1], sigma_e, etc.) están en los rownames,
  # los pasamos a una columna propia para que salgan en el CSV
  df_diagnostico$parametro <- rownames(resumen_stan)
  
  # Reordenamos y seleccionamos lo importante (ponemos Parametro primero)
  # Agregué 'mean' y 'sd' porque ayudan a dar contexto, pero puedes quitarlos si solo quieres Rhat/n_eff
  df_diagnostico <- df_diagnostico %>%
    select(parametro, n_eff, Rhat, mean, sd, everything())
  
  # Guardamos el archivo
  nombre_csv_diag <- paste0("diagnostico_stan_mes_", m, ".csv")
  write.csv(df_diagnostico, file = file.path(output_dir, nombre_csv_diag), row.names = FALSE)
  
  message(paste("Diagnósticos guardados en:", nombre_csv_diag))

  # ============================================================================
  # 3.2 GUARDAR TRACEPLOTS (CONVERGENCIA DE BETAS)
  # ============================================================================
# ============================================================================
  # 3.2 GUARDAR TRACEPLOTS CON RHAT Y NEFF EN EL TÍTULO
  # ============================================================================
  message("Generando Traceplots informativos...")

  # 1. Extraemos solo las cadenas de los betas en un array
  # Esto nos da un objeto de dimensión: [iteraciones, cadenas, parametros]
  array_betas <- as.array(fit, pars = "beta")
  
  # 2. Creamos los nuevos nombres personalizados
  nuevos_nombres <- character(length(cols_predictores))
  
  for(i in 1:length(cols_predictores)) {
    # Nombre de la variable (ej: "precipitacion")
    nombre_var <- cols_predictores[i]
    
    # Buscamos sus estadísticos en el resumen que calculamos en el paso 3.1
    # El nombre en stan es "beta[1]", "beta[2]", etc.
    nombre_param_stan <- paste0("beta[", i, "]")
    
    rhat_val <- round(resumen_stan[nombre_param_stan, "Rhat"], 3)
    neff_val <- round(resumen_stan[nombre_param_stan, "n_eff"], 0)
    
    # Creamos la etiqueta formateada
    # Usamos \n para que quede en dos líneas y no se corte
    nuevos_nombres[i] <- paste0(nombre_var, "\nRhat: ", rhat_val, " | Neff: ", neff_val)
  }
  
  # 3. Asignamos estos nuevos nombres al array
  # bayesplot usará estos nombres para los títulos de las cajitas
  dimnames(array_betas)$parameters <- nuevos_nombres
  
  # 4. Graficamos pasando el array renombrado
  grafica_trace <- mcmc_trace(array_betas) +
    labs(
      title = paste("Convergencia de Betas - Mes", m),
      subtitle = "Diagnósticos de convergencia incorporados",
      x = "Iteración",
      y = "Valor"
    ) +
    theme_minimal() +
    theme(
      legend.position = "top",
      strip.text = element_text(face = "bold", size = 10) # Hace el título de cada beta más legible
    )

  # 5. Guardar (Formato panorámico)
  nombre_trace <- paste0("traceplot_betas_mes_", m, ".png")
  
  ggsave(
    filename = file.path(output_dir, nombre_trace), 
    plot = grafica_trace, 
    width = 12, 
    height = 4, 
    dpi = 300, 
    bg = "white"
  )
  
  message(paste("Traceplot guardado con etiquetas en:", nombre_trace))
}

message("¡Proceso de 12 meses finalizado con éxito!")