data {
  int<lower=0> N;          // Total observaciones
  int<lower=0> K;          // Total estaciones
  int<lower=0> D;          // Total días
  int<lower=0> P;          // Total predictores
  
  int<lower=1, upper=K> estacion_id[N]; 
  int<lower=1, upper=D> dia_id[N]; 
  
  matrix[N, P] X;          // ¡IMPORTANTE: Predictores normalizados!
  vector[N] log_pm10;      // Variable respuesta en escala Log
}

parameters {
  real alpha;              
  vector[P] beta;          
  
  // Parámetros "crudos" para la optimización No-Centrada
  vector[K] z_estacion_raw; 
  vector[D] u_dia_raw;      // Ruido para el proceso AR(1)
  
  real<lower=0> sigma_z;   
  real<lower=0> sigma_u;   
  real<lower=0> sigma_e;   
  
  real<lower=-1, upper=1> rho; // Correlación temporal
}

transformed parameters {
  // Reconstrucción de los efectos reales
  vector[K] z_estacion = z_estacion_raw * sigma_z;
  vector[D] u_dia;
  
  // Proceso AR(1) construido manualmente para No-Centrado
  // t=1
  u_dia[1] = u_dia_raw[1] * sigma_u / sqrt(1 - rho^2);
  // t=2..D
  for (t in 2:D) {
    u_dia[t] = rho * u_dia[t-1] + u_dia_raw[t] * sigma_u;
  }
}

model {
  // --- 1. PRIORS (Ajustadas al Paper & Escala Log) ---
  
  // El paper usa priors vagas para efectos fijos
  alpha ~ normal(0, 100);
  beta ~ normal(0, 100);

  // PC Priors para escala Log (donde la varianza suele ser < 1)
  // P(sigma > 1) = 0.01  --> lambda ~ 4.6
  sigma_z ~ exponential(4.6);
  sigma_u ~ exponential(4.6);
  sigma_e ~ exponential(4.6);
  
  rho ~ uniform(-1, 1); 

  // --- 2. JERARQUÍAS (No-Centradas) ---
  // Muestreamos de normales estándar (0,1) que es más fácil para Stan
  z_estacion_raw ~ std_normal(); 
  u_dia_raw ~ std_normal(); 

  // --- 3. LIKELIHOOD ---
  log_pm10 ~ normal(alpha + X * beta + z_estacion[estacion_id] + u_dia[dia_id], sigma_e);
}
