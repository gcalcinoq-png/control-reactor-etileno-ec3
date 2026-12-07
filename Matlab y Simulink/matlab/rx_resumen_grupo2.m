function rx_resumen_grupo2(M,B)
clc;
fprintf('REACTOR DE POLIMERIZACION DE ETILENO | GRUPO 2\n');
fprintf('===============================================================\n');
fprintf('COMPARACION: 18 horas simuladas | misma planta y perturbaciones\n');
fprintf('%-8s %10s %10s %12s %13s\n','Control','MAE (K)','RMSE (K)','IAE (K.h)','Cambio Tw (K)');
for j=1:height(M)
    fprintf('%-8s %10.4f %10.4f %12.4f %13.1f\n',char(M.Controlador(j)), ...
        M.MAE_K(j),M.RMSE_K(j),M.IAE_K_h(j),M.Variacion_Tw_K(j));
end
fprintf('\nMAE: error medio. RMSE: penaliza errores grandes. IAE: error acumulado.\n');
fprintf('Cambio Tw: suma de cambios del mando de agua, no temperatura final.\n');
fprintf('AISMC tiene el menor MAE, RMSE e IAE de los tres en este ensayo.\n');
fprintf('Reduce MAE %.2f %% frente a PID y %.2f %% frente a SMC.\n', ...
    100*(1-M.MAE_K(3)/M.MAE_K(1)),100*(1-M.MAE_K(3)/M.MAE_K(2)));
fprintf('Requiere mas cambios de enfriamiento: no gana en todos los criterios.\n');
v=readtable(fullfile(fileparts(mfilename('fullpath')),'..','resultados','verificacion_A.csv'));
fprintf('Diferencia maxima MATLAB-Simulink: %.3g K.\n',v.Diferencia_MATLAB_Simulink_K);
if nargin>1
    fprintf('\nPRUEBA DE 10 s | control AISMC local en MATLAB\n');
    fprintf('Simulado: %.3f s | reloj medido: %.3f s | periodo: %.3f s\n',B.Simulado_s,B.Reloj_s,B.Ts_s);
    fprintf('Muestras: %d | perdidas: %d | retraso maximo: %.1f ms\n',B.Acuses,B.Perdidas,1000*B.Retraso_max_s);
    fprintf('Tiempo total con preparacion y cierre: %.3f s.\n',B.Llamada_completa_s);
    fprintf('En t=2 s: agua +5 K. En t=5 s: consigna 360 -> 361 K.\n');
    fprintf('Se verifican reloj, muestras y accion; el reactor cambia lentamente.\n');
    fprintf('Es sincronizacion por software, no tiempo real duro ni PLC fisico.\n');
end
fprintf('\nAPORTE: planta Simulink + control ST propuesto para CompactLogix L33ER.\n');
fprintf('PRUEBA_B: OPC UA y ST local. Falta validar Studio 5000, PLC y SCADA.\n');
fprintf('Figuras y tablas guardadas en resultados. Ejecucion terminada.\n');
end
