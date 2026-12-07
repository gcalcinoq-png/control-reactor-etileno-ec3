%% REACTOR DE POLIMERIZACION DE ETILENO
rxRoot = fileparts(mfilename('fullpath'));
cd(rxRoot);
addpath(fullfile(rxRoot,'matlab'),'-begin');
modeloPLC = rx_crear_demo10("laboratorio",5);
open_system(modeloPLC);
set_param(modeloPLC,'Location',[40 60 1260 850]);
set_param(modeloPLC,'ZoomFactor','FitSystem');
save_system(modeloPLC);
configPLC = jsondecode(fileread(fullfile(rxRoot,'python','config_laboratorio.json')));
clc;
fprintf('GRUPO 2 | INFORME FINAL EC3\n');
fprintf('REACTOR DE POLIMERIZACION DE ETILENO\n');
fprintf('==============================================\n');
fprintf('Planta: Simulink | Control propuesto: PLC L33ER\n');
fprintf('Modo: AISMC | Enlace seleccionado: OPC UA\n');
fprintf('Duracion simulada: 10 s | Paso de planta: 0.05 s\n');
fprintf('Muestreo OPC: 0.50 s | Muestras previstas: 21\n');
fprintf('Presupuesto de respuesta: 0.40 s | Vigilancia: 2 s\n');
fprintf('Tarea propuesta en PLC: 10 ms\n');
fprintf('Entrada: REAL[48] | Respuesta: REAL[20]\n');
fprintf('PC -> cliente OPC UA -> servidor/driver Logix -> PLC\n');
if ~configPLC.configured
    fprintf('\nESTADO: preparado sin conexion fisica.\n');
    fprintf('Completar endpoint, NodeId y certificados del servidor.\n');
    fprintf('Importar y compilar L5X en Studio 5000; crear tarea de 10 ms.\n');
    fprintf('Despues iniciar puente y ejecutar PRUEBA_PLC_PROPUESTA.\n');
else
    fprintf('\nConfiguracion declarada; verificar el enlace antes de Run.\n');
end
print(['-s' modeloPLC],'-dpng','-r160',fullfile(rxRoot,'resultados','configuracion_PLC_EC3.png'));
estadoEC3 = struct('modelo',modeloPLC,'planta_paso_s',0.05, ...
    'control_periodo_s',0.5,'duracion_s',10,'muestras_previstas',21, ...
    'OPC_seleccionado',true,'PLC_fisico_verificado',false);
fidEC3=fopen(fullfile(rxRoot,'resultados','preparacion_PLC_EC3.json'),'w');
fprintf(fidEC3,'%s',jsonencode(estadoEC3));fclose(fidEC3);
fprintf('\nCONFIGURACION_EC3_PREPARADA\n');
