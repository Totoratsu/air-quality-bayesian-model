library(INLA)
library(tidyverse)

# Lista para guardar los resultados de cada mes
resultados_lista <- list()
script_dir <- dirname(rstudioapi::getActiveDocumentContext()$path)

# Bucle para recorrer del mes 1 al 12
for (m in 1:12) {
  df_mes <- read.csv(file.path(script_dir, "..", "data", "transform", paste0("mes-", m, ".csv")))

  # 2. LIMPIEZA Y PREPARACIÓN (Igual que en el paper)
  # Aplicamos logaritmo al PM10. Sumamos 1 para evitar log(0).
  df_mes$log_pm10 <- log(df_mes$pm10 + 1)

  # 3. DEFINIR FÓRMULA
  # Usamos 'estacion' como indicaste para el efecto aleatorio (iid)
  # Esto captura que cada estación tiene un nivel base de contaminación distinto
  formula <- log_pm10 ~ 1 + precipitacion + temperatura + presion + 
             f(estacion, model = "iid")

  # 4. EJECUTAR INLA
  message(paste("Procesando mes:", m, "..."))

  model <- inla(formula,
                data = df_mes,
                family = "gaussian",
                control.predictor = list(compute = TRUE),
                control.compute = list(dic = TRUE, waic = TRUE))

  # 5. EXTRAER RESULTADOS (Intercepto y Betas)
  fixed_effects <- model$summary.fixed %>%
    rownames_to_column(var = "parametro") %>%
    mutate(mes = m)

  resultados_lista[[m]] <- fixed_effects
}

# Unir todo en un solo dataframe
resultados_finales <- bind_rows(resultados_lista)

# --- GRAFICAR ---

# Convertir número de mes a etiqueta
resultados_finales$nombre_mes <- factor(resultados_finales$mes, 
                                        levels = 1:12,
                                        labels = c("Ene", "Feb", "Mar", "Abr", "May", "Jun", 
                                                   "Jul", "Ago", "Sep", "Oct", "Nov", "Dic"))

# Crear gráfica de coeficientes (Betas)
ggplot(resultados_finales, aes(x = mean, y = nombre_mes)) +
  geom_vline(xintercept = 0, linetype = "dashed", color = "red", alpha=0.5) +
  # Puntos y barras de error (Intervalo de Credibilidad 95%)
  geom_pointrange(aes(xmin = `0.025quant`, xmax = `0.975quant`), 
                  color = "#2c3e50", size = 0.4) +
  facet_wrap(~parametro, scales = "free_x") +
  labs(title = "Efecto de variables climáticas en PM10 (Medellín)",
       subtitle = "Coeficientes estimados por mes usando INLA",
       x = "Valor del Efecto (Beta)",
       y = NULL) +
  theme_minimal() +
  theme(panel.border = element_rect(color = "grey", fill = NA))