# Anexos del proyecto EC3

## Diagramas

- [Cálculo discreto del AISMC](diagrama_control.tex). Muestra cómo se combinan la dinámica nominal y la acción robusta para obtener la potencia solicitada.
- [Plano Ethernet](plano_red.tex). Muestra el cableado propuesto entre Simulink, el servidor OPC, el PLC y la estación SCADA.

Los diagramas son originales del grupo y están en formato TikZ. `diagramas.tex` permite compilarlos en un PDF aparte con `pdflatex diagramas.tex`.

## Registros y código

| Prueba o componente | Archivo o carpeta | Qué se verifica |
| --- | --- | --- |
| Comparación de 18 h | [Métricas](../Matlab%20y%20Simulink/resultados/metricas_18h.csv), [señales](../Matlab%20y%20Simulink/resultados/senales_18h.csv) y [verificación A](../Matlab%20y%20Simulink/resultados/verificacion_A.csv) | AISMC obtuvo un MAE de 0,1136 K, frente a 0,1232 K del SMC y 0,1285 K del PID. Las tres ramas usan el mismo escenario. |
| Comunicación OPC local de 10 s | [Resumen](../Matlab%20y%20Simulink/resultados/verificacion_B_local_m5.csv) y [muestras](../Matlab%20y%20Simulink/resultados/muestras_B_local_m5.csv) | Se registraron 21 muestras con periodo nominal de 500 ms. El controlador se ejecutó en el intérprete ST y la duración de reloj fue 10,172 s. |
| Repetición OPC local | [Resumen](../Matlab%20y%20Simulink/resultados/verificacion_B_local_m5_repeticion_EC3.csv) y [muestras](../Matlab%20y%20Simulink/resultados/muestras_B_local_m5_repeticion_EC3.csv) | Se obtuvieron 21 respuestas en 10,034 s de reloj, con un retraso máximo de 52,5 ms respecto al calendario y un tiempo completo de 45,448 s. |
| Prueba MATLAB de 10 s | [Resumen](../Matlab%20y%20Simulink/resultados/verificacion_B_matlab_m5.csv) y [muestras](../Matlab%20y%20Simulink/resultados/muestras_B_matlab_m5.csv) | Control local sin OPC, con 51 muestras a 200 ms nominales. |
| Programa ST | [Código, importación L5X y mapas](../Matlab%20y%20Simulink/plc) y [verificación del intérprete](../Matlab%20y%20Simulink/resultados/verificacion_ST_v5.json) | El intérprete comprueba la acción de enfriamiento, rechazo de tramas inválidas, vigilancia y reinicio. La compilación en Studio 5000 y el enlace con el equipo físico corresponden al montaje propuesto. |
