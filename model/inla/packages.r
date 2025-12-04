# Configurar repositorios
options(repos = c(CRAN = "https://cloud.r-project.org",
                  INLA = "https://inla.r-inla-download.org/R/stable"))

# 1. Matrix: Necesaria para el álgebra lineal de INLA (suele venir con R, pero mejor asegurar).
# 2. Tidyverse: Necesaria para tu código de limpieza (dplyr) y gráficas (ggplot2).
install.packages(c("Matrix", "tidyverse"), dependencies = TRUE)
runjags
# 3. INLA: El motor del modelo bayesiano.
install.packages("INLA", dependencies = TRUE)
