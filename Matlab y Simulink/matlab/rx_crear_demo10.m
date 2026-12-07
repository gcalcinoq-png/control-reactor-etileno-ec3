function mdl=rx_crear_demo10(target,mode)
folder=fileparts(mfilename('fullpath'));
source='REACTOR_DE_POLIMERIZACION_DE_ETILENO';
mdl='REACTOR_ETILENO_10s';
if ~isfile(fullfile(folder,[source '.slx'])),rx_crear_validado;end
load_system(fullfile(folder,[source '.slx']));
if bdIsLoaded(mdl),close_system(mdl,0);end
new_system(mdl);
P=rx_validado_parametros;
P.Stop=10;P.Sample=.2;P.Step=.05;P.Watchdog=.8;P.Article.Demo10=true;
if target~="matlab",P.Sample=.5;P.Watchdog=2;end
ws=get_param(mdl,'ModelWorkspace');
assignin(ws,'PArticulo',P);
C=struct('Port',48550,'RpcTimeout',.65,'Timeout',.18,'Target','servidor_simulado_ST');
if target~="matlab",C.Timeout=.4;C.RpcTimeout=1;end
if target=="laboratorio",C.Target='laboratorio';end
assignin(ws,'OPCArticulo',C);
names={'PID','SMC','AISMC'};name=names{mode-2};
P.Mode=mode;P.RealClock=true;P.UseOPC=target~="matlab";
assignin(ws,['P_' name],P);
set_param(mdl,'SolverType','Fixed-step','Solver','ode4','FixedStep','0.05', ...
    'StopTime','10','ReturnWorkspaceOutputs','on','EnablePacing','off', ...
    'PostLoadFcn','addpath(fileparts(get_param(bdroot,''FileName'')));');
add_block([source '/Tiempo_s'],[mdl '/Tiempo_s'],'Position',[30 90 70 120]);
add_block([source '/Perfil_comun'],[mdl '/Perfil_comun'],'Position',[125 70 265 125]);
add_block([source '/Dividir_perfil'],[mdl '/Dividir_perfil'],'Position',[300 70 305 140]);
add_block([source '/Referencia_suave'],[mdl '/Referencia_suave'],'Position',[350 135 495 185]);
add_block([source '/' name],[mdl '/' name],'Position',[550 180 695 270]);
add_block([source '/Registro_referencia'],[mdl '/Registro_referencia'],'Position',[545 110 665 135]);
add_block([source '/Registro_' name],[mdl '/Registro_' name],'Position',[800 275 935 305]);
add_block('simulink/Sinks/Scope',[mdl '/Temperatura_K'],'Position',[800 75 925 145],'NumInputPorts','2');
cfg=get_param([mdl '/Temperatura_K'],'ScopeConfiguration');
cfg.AxesScaling='Auto';cfg.TimeSpan='10';cfg.ShowLegend=true;
add_block('simulink/Sinks/Terminator',[mdl '/Refrigerante_registrado'],'Position',[740 220 760 240]);
add_block('simulink/Sinks/Terminator',[mdl '/Superficie_registrada'],'Position',[740 305 760 325]);
add_block('simulink/Sinks/Display',[mdl '/Segundos_simulados'],'Position',[125 340 270 375]);
pairs={'Tiempo_s/1','Perfil_comun/1';'Perfil_comun/1','Dividir_perfil/1'; ...
    'Dividir_perfil/2','Referencia_suave/1';'Referencia_suave/1','Registro_referencia/1'; ...
    'Dividir_perfil/1',[name '/1'];'Referencia_suave/1',[name '/2'];'Tiempo_s/1',[name '/3']; ...
    'Dividir_perfil/2','Temperatura_K/1';[name '/1'],'Temperatura_K/2'; ...
    [name '/2'],'Refrigerante_registrado/1';[name '/3'],['Registro_' name '/1']; ...
    [name '/4'],'Superficie_registrada/1';'Tiempo_s/1','Segundos_simulados/1'};
for j=1:size(pairs,1),add_line(mdl,pairs{j,1},pairs{j,2},'autorouting','on');end
note=Simulink.Annotation(mdl,'REACTOR DE POLIMERIZACION DE ETILENO');note.Position=[300 15];
set_param(mdl,'ZoomFactor','FitSystem');
save_system(mdl,fullfile(folder,[mdl '.slx']));
end
