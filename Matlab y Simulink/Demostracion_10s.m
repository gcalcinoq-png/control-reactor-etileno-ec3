% Prueba de 10 segundos de planta simulada con reloj de la PC.
% Este modo no necesita un servidor OPC ni un PLC conectado.
carpeta = fileparts(mfilename('fullpath'));
addpath(fullfile(carpeta,'matlab'),'-begin');
informe_tiempo = rx_validado_10s("matlab",5,true);
disp(informe_tiempo);
% PRUEBA_B ejecuta el modo con OPC local, siguiendo INSTRUCCIONES.md.
