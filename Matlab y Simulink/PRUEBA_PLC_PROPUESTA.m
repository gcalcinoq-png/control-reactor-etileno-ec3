% Ejecutar solo con el enlace de laboratorio configurado y verificado.
rxRoot = fileparts(mfilename('fullpath'));
cfg = jsondecode(fileread(fullfile(rxRoot,'python','config_laboratorio.json')));
assert(cfg.configured, 'Completar y verificar primero config_laboratorio.json.');
addpath(fullfile(rxRoot,'matlab'),'-begin');
reporte_PLC = rx_validado_10s("laboratorio",5,true);
