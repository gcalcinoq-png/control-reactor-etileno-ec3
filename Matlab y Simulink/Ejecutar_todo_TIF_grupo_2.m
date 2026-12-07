%% REACTOR DE POLIMERIZACION DE ETILENO
carpeta = fileparts(mfilename('fullpath'));
cd(carpeta);
addpath(fullfile(carpeta,'matlab'),'-begin');
clc;
fprintf('GRUPO 2 | Comparacion PID, SMC y AISMC\n');
fprintf('Calculando 18 horas simuladas. Espere los resultados...\n');
metricas = rx_validado_resultados(true,true);
fprintf('Ejecutando ahora 10 segundos al ritmo del reloj...\n');
reporte_10s = rx_validado_10s("matlab",5,true);
rx_resumen_grupo2(metricas,reporte_10s);
