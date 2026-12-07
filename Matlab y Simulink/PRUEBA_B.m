% Ensayo con reloj de pared, opcionalmente por OPC UA y ST local.
rxRoot=fileparts(mfilename('fullpath'));
addpath(fullfile(rxRoot,'matlab'),'-begin');
reporte_B=rx_validado_10s("local",5,true);
