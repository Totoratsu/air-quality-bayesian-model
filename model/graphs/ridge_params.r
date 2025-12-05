# install.packages("ggridges")
library(ggridges)
library(dplyr)
library(tidyr)
library(ggplot2)

# 1. PREPARACIÓN DE DATOS (ESTILO BUCLE)

# Lista para guardar los datos de PM10 de cada mes
lista_pm10_total <- list()

# Asumo que tienes una lista 'lista_datos_mes' donde cada elemento es el dataframe de ese mes.
# Si tus datos están dentro del objeto stan, avísame, pero lo normal es tenerlos en el input.
for (m in 1:12) {
  
  # Validación: Si no hay datos para ese mes, saltamos
  if (is.null(lista_datos_mes[[m]])) next 
  
  # Extraemos el dataframe del mes correspondiente
  df_temp <- lista_datos_mes[[m]]
  
  # Seleccionamos solo la columna de PM10 (Asegúrate que se llame así o ajusta el nombre)
  # Creamos un dataframe temporal pequeño solo con el valor
  df_extract <- data.frame(
    Valor = df_temp$PM10 
  )
  
  # Agregamos columna de Mes (convertimos a Factor para ordenar)
  # Usamos month.name[m] para que ponga "January", "February", etc.
  df_extract$Mes <- factor(month.name[m], levels = month.name) 
  
  # Guardamos en la lista
  lista_pm10_total[[m]] <- df_extract
}

# Unimos todo en un solo dataframe gigante
df_pm10_ridges <- bind_rows(lista_pm10_total)

# Invertimos el orden de los meses (Diciembre arriba, Enero abajo)
df_pm10_ridges$Mes <- factor(df_pm10_ridges$Mes, levels = month.name)


# 2. GRAFICAR (RIDGE PLOT)

grafica_pm10 <- ggplot(df_pm10_ridges, aes(x = Valor, y = Mes, fill = ..x..)) + # fill=..x.. para gradiente
  
  # Usamos gradient para que se vea más oscuro donde hay más contaminación
  geom_density_ridges_gradient(
    scale = 2.0,           # Superposición de montañas
    rel_min_height = 0.01, # Cortar colas infinitas
    color = "white",       # Borde blanco para separar meses visualmente
    size = 0.3
  ) +
  
  # Paleta de colores cálida (Amarillo -> Rojo -> Morado) ideal para contaminación
  scale_fill_viridis_c(name = "PM10", option = "magma") +
  
  # Línea vertical de referencia (ej. Norma diaria Colombia: 75 ug/m3 o anual 37)
  geom_vline(xintercept = 37, linetype = "dashed", color = "black", alpha = 0.5) +
  
  theme_minimal() +
  labs(title = "Distribución Mensual de PM10",
       subtitle = "Variabilidad de la concentración de material particulado",
       x = "Concentración PM10",
       y = NULL) +
  
  theme(
    panel.grid.major.y = element_line(color = "grey95", linetype = "dotted"),
    panel.grid.major.x = element_line(color = "grey90"),
    panel.grid.minor = element_blank(),
    axis.text.y = element_text(size = 10, face = "bold", color = "black"),
    legend.position = "right",
    plot.title = element_text(hjust = 0.5)
  ) +
  
  # IMPORTANTE: El PM10 suele tener colas muy largas (valores extremos). 
  # Con esto hacemos zoom en la parte importante (ej. 0 a 150). Ajusta según tus datos.
  coord_cartesian(xlim = c(0, 150))

# Mostrar
print(grafica_pm10)

# Guardar
ggsave(file.path(script_dir, "resultados", "RidgePlot_PM10_Mensual.png"), 
       grafica_pm10, width = 10, height = 8, dpi = 300, bg = "white")