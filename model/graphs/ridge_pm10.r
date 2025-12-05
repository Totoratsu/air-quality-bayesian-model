# install.packages("viridis")

message(">>> Generando gráfico de Crestas (Ridge Plot) consolidado...")

library(ggridges)
library(viridis)

# Lista para recolectar los datos limpios
lista_para_grafico <- list()

# Leemos los CSVs que tu código acaba de generar en 'output_dir'
for (m in 1:12) {
  
  nombre_csv <- paste0("resultados_mes_", m, ".csv")
  ruta_csv <- file.path(script_dir, "..", "..", "data", "results", "bogota2023", nombre_csv)
  
  # Verificamos si el archivo existe (por si el modelo falló en algún mes)
  if (!file.exists(ruta_csv)) {
    next 
  }
  
  # Leemos el archivo procesado
  df_temp <- read.csv(ruta_csv)
  
  # Extraemos solo lo necesario para no llenar la memoria
  # NOTA: Aquí usamos 'pm10' (Datos Reales). 
  # Si quieres graficar la distribución que predijo el modelo, cambia 'pm10' por 'pred_mediana'
  df_extract <- data.frame(
    Valor = df_temp$pm10 
  )
  
  # Agregamos el nombre del mes como factor ordenado
  df_extract$Mes <- factor(month.name[m], levels = month.name)
  
  lista_para_grafico[[m]] <- df_extract
}

# Unimos todo en un dataframe final
df_ridges_final <- bind_rows(lista_para_grafico)

# Invertimos el factor Mes para que Diciembre quede arriba y Enero abajo (Estándar visual)
df_ridges_final$Mes <- factor(df_ridges_final$Mes, levels = month.name)

# --- CREACIÓN DEL GRÁFICO ---

grafica_ridges <- ggplot(df_ridges_final, aes(x = Valor, y = Mes, fill = ..x..)) +
  
  geom_density_ridges_gradient(
    scale = 2.0,           # Altura de las montañas (superposición)
    rel_min_height = 0.01, # Cortar colas insignificantes
    color = "white",       # Borde de las líneas
    size = 0.3
  ) +
  
  # Paleta térmica: Magma es excelente para indicar intensidad/contaminación
  scale_fill_viridis_c(name = "PM10\n(µg/m³)", option = "magma") +
  
  # Líneas de referencia (Normas de calidad del aire)
  geom_vline(xintercept = 37, linetype = "dashed", color = "black", alpha = 0.6) +
  annotate("text", x = 40, y = 12.5, label = "Norma Anual", size = 3, hjust = 0, color="black") +
  
  # Estética
  theme_minimal() +
  labs(
    title = "Distribución Anual de PM10 en Bogotá",
    subtitle = "Variabilidad mensual de las concentraciones observadas",
    x = "Concentración PM10 (µg/m³)",
    y = NULL
  ) +
  
  theme(
    panel.grid.major.y = element_line(color = "grey95", linetype = "dotted"),
    panel.grid.major.x = element_line(color = "grey90"),
    panel.grid.minor = element_blank(),
    axis.text.y = element_text(size = 11, face = "bold", color = "black"),
    plot.title = element_text(hjust = 0.5, face = "bold", size = 14),
    plot.subtitle = element_text(hjust = 0.5),
    legend.position = "right"
  ) +
  
  # ZOOM: Cortamos el eje X para ignorar valores extremos que aplanan el gráfico.
  # Ajusta el 150 según tus datos reales.
  coord_cartesian(xlim = c(0, 150))

# --- GUARDAR ---

ruta_plot_final <- file.path(output_dir, "RidgePlot_PM10_Consolidado.png")

ggsave(ruta_plot_final, grafica_ridges, width = 10, height = 8, dpi = 300, bg = "white")

print(grafica_ridges)
message(paste("Gráfico Ridge guardado en:", ruta_plot_final))