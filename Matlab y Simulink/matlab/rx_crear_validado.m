function mdl=rx_crear_validado()
% Tres plantas iguales, con controladores independientes y escenario comun.
mdl='REACTOR_DE_POLIMERIZACION_DE_ETILENO';
folder=fileparts(mfilename('fullpath'));
load_system('simulink');
if bdIsLoaded(mdl),close_system(mdl,0);end
new_system(mdl);
P=rx_validado_parametros;
algorithms={'PID','SMC','AISMC'};
modes=[3 4 5];
ws=get_param(mdl,'ModelWorkspace');
assignin(ws,'PArticulo',P);
assignin(ws,'OPCArticulo',struct());
for j=1:3
    P.Mode=modes(j);
    assignin(ws,['P_' algorithms{j}],P);
end
set_param(mdl,'SolverType','Fixed-step','Solver','ode4','FixedStep','PArticulo.Step', ...
    'StopTime','PArticulo.Stop','ReturnWorkspaceOutputs','on','EnablePacing','off', ...
    'PostLoadFcn','addpath(fileparts(get_param(bdroot,''FileName'')));', ...
    'Location',[40 70 1250 710]);

block(mdl,'Sources/Digital Clock','Tiempo_s',[25 45 65 75],'SampleTime','PArticulo.Sample');
equation(mdl,'Perfil_comun',[115 35 265 85],'rx_articulo_escenario','PArticulo',1,6);
demux(mdl,'Dividir_perfil',[305 35 310 105],'[5 1]');
block(mdl,'Ports & Subsystems/Subsystem','Referencia_suave',[355 96 493 138]);
reference([mdl '/Referencia_suave']);
scope(mdl,'Temperatura_K',[805 133 930 205],4);
scope(mdl,'Refrigerante_K',[805 300 930 368],3);
scope(mdl,'Perturbaciones',[430 490 555 535],1);
scope(mdl,'Superficies_K_s',[805 490 930 535],2);
logger(mdl,'Registro_referencia',[550 90 660 120],'referencia_control');
wire(mdl,'Referencia_suave/1','Registro_referencia/1');
logger(mdl,'Registro_perfil',[315 530 410 555],'perfil_articulo');
wire(mdl,'Tiempo_s/1','Perfil_comun/1');
wire(mdl,'Perfil_comun/1','Dividir_perfil/1');
wire(mdl,'Dividir_perfil/2','Referencia_suave/1');
wire(mdl,'Dividir_perfil/2','Temperatura_K/1','Consigna');
wire(mdl,'Dividir_perfil/1','Perturbaciones/1');
wire(mdl,'Perfil_comun/1','Registro_perfil/1');

for j=1:3
    label=algorithms{j}; y=167+105*(j-1);
    block(mdl,'Ports & Subsystems/Subsystem',label,[560 y 688 y+66], ...
        'BackgroundColor','lightBlue');
    branch([mdl '/' label],['P_' label]);
    wire(mdl,'Dividir_perfil/1',[label '/1']);
    wire(mdl,'Referencia_suave/1',[label '/2']);
    wire(mdl,'Tiempo_s/1',[label '/3']);
    wire(mdl,[label '/1'],sprintf('Temperatura_K/%d',j+1),label);
    wire(mdl,[label '/2'],sprintf('Refrigerante_K/%d',j),[label ' T_w']);
    reg=['Registro_' label];
    logger(mdl,reg,[980 y+30 1075 y+57],['datos_' label]);
    wire(mdl,[label '/3'],[reg '/1']);
    if j>1
        wire(mdl,[label '/4'],sprintf('Superficies_K_s/%d',j-1),[label ' s']);
    else
        block(mdl,'Sinks/Terminator','Superficie_PID',[725 226 745 246]);
        wire(mdl,[label '/4'],'Superficie_PID/1');
    end
end
note=Simulink.Annotation(mdl,'REACTOR DE POLIMERIZACION DE ETILENO');
note.Position=[500 -10];
set_param(mdl,'ZoomFactor','FitSystem');
save_system(mdl,fullfile(folder,[mdl '.slx']));
end

function reference(sys)
Simulink.SubSystem.deleteContents(sys);
block(sys,'Sources/In1','Consigna',[15 35 45 55]);
mux(sys,'Entrada',[85 35 90 110],2);
equation(sys,'Filtro',[130 37 255 83],'rx_ref_rhs','PArticulo',3,2);
block(sys,'Continuous/Integrator','r_y_rd',[305 36 340 79],'InitialCondition','PArticulo.ref0');
demux(sys,'Derivadas',[280 135 285 190],'2');
block(sys,'Sinks/Terminator','No_usado',[330 132 350 152]);
mux(sys,'Referencia',[415 55 420 205],2);
block(sys,'Sinks/Out1','r_rd_rdd',[460 120 490 140]);
wire(sys,'Consigna/1','Entrada/1');
wire(sys,'r_y_rd/1','Entrada/2');
wire(sys,'Entrada/1','Filtro/1');
wire(sys,'Filtro/1','r_y_rd/1');
wire(sys,'Filtro/1','Derivadas/1');
wire(sys,'Derivadas/1','No_usado/1');
wire(sys,'r_y_rd/1','Referencia/1');
wire(sys,'Derivadas/2','Referencia/2');
wire(sys,'Referencia/1','r_rd_rdd/1');
end

function branch(sys,p)
Simulink.SubSystem.deleteContents(sys);
block(sys,'Sources/In1','Perturbaciones',[25 290 55 310],'Port','1');
block(sys,'Sources/In1','Referencia',[25 64 55 84],'Port','2');
block(sys,'Sources/In1','Tiempo',[25 108 55 128],'Port','3');
mux(sys,'Entrada_control',[130 40 135 142],3);
block(sys,'User-Defined Functions/Level-2 MATLAB S-Function','Control',[185 50 340 120], ...
    'FunctionName','rx_sfun_validado','Parameters',[p ',OPCArticulo'],'BackgroundColor','lightBlue');
demux(sys,'Senales_control',[374 30 379 145],'[1 1 1 4 1 7 1 2]');
block(sys,'Sinks/Terminator','Error_calculado',[425 42 445 62]);
block(sys,'Sinks/Terminator','Datos_auxiliares',[425 81 445 101]);
block(sys,'Sinks/Terminator','Diagnosticos_registrados',[425 113 445 133]);
block(sys,'Sinks/Terminator','Reloj_RTT_registrados',[425 133 445 153]);
mux(sys,'Entrada_refrigerante',[477 150 482 207],2);
equation(sys,'Mando_Tw',[520 147 652 195],'rx_articulo_refrigerante',p,4,1);
block(sys,'Discrete/Zero-Order Hold','Retener_Tw',[678 153 728 190],'SampleTime','PArticulo.Sample');
demux(sys,'Dividir_perfil',[124 265 129 325],'[4 1]');
block(sys,'Sinks/Terminator','Datos_perfil',[165 261 185 281]);
block(sys,'Math Operations/Sum','Tw_real',[772 172 797 202],'Inputs','++');
mux(sys,'Entrada_planta',[360 232 365 320],3);
equation(sys,'Balance_no_lineal',[415 245 575 292],'rx_articulo_planta',p,9,3);
block(sys,'Continuous/Integrator','Estados_c_T_q',[630 244 669 288],'InitialCondition',[p '.x0']);
demux(sys,'Dividir_estados',[718 230 723 305],'[1 1 1]');
block(sys,'Sinks/Terminator','c_registrada',[775 233 795 253]);
block(sys,'Sinks/Terminator','q_registrada',[775 287 795 307]);
mux(sys,'Datos',[860 336 865 455],8);
block(sys,'Sinks/Out1','Temperatura',[925 263 955 283],'Port','1');
block(sys,'Sinks/Out1','Refrigerante',[925 180 955 200],'Port','2');
block(sys,'Sinks/Out1','Registro',[925 377 955 397],'Port','3');
block(sys,'Sinks/Out1','Superficie',[925 427 955 447],'Port','4');
wire(sys,'Senales_control/3','Superficie/1');

wire(sys,'Estados_c_T_q/1','Entrada_control/1');
wire(sys,'Referencia/1','Entrada_control/2');
wire(sys,'Tiempo/1','Entrada_control/3');
wire(sys,'Entrada_control/1','Control/1');
wire(sys,'Control/1','Senales_control/1');
wire(sys,'Senales_control/2','Error_calculado/1');
wire(sys,'Senales_control/4','Datos_auxiliares/1');
wire(sys,'Senales_control/6','Diagnosticos_registrados/1');
wire(sys,'Senales_control/8','Reloj_RTT_registrados/1');
wire(sys,'Estados_c_T_q/1','Entrada_refrigerante/1');
wire(sys,'Senales_control/1','Entrada_refrigerante/2','Potencia solicitada W');
wire(sys,'Entrada_refrigerante/1','Mando_Tw/1');
wire(sys,'Mando_Tw/1','Retener_Tw/1');
wire(sys,'Perturbaciones/1','Dividir_perfil/1');
wire(sys,'Dividir_perfil/1','Datos_perfil/1');
wire(sys,'Dividir_perfil/2','Tw_real/2');
wire(sys,'Retener_Tw/1','Tw_real/1');
wire(sys,'Estados_c_T_q/1','Entrada_planta/1');
wire(sys,'Retener_Tw/1','Entrada_planta/2');
wire(sys,'Perturbaciones/1','Entrada_planta/3');
wire(sys,'Entrada_planta/1','Balance_no_lineal/1');
wire(sys,'Balance_no_lineal/1','Estados_c_T_q/1');
wire(sys,'Estados_c_T_q/1','Dividir_estados/1');
wire(sys,'Dividir_estados/1','c_registrada/1');
wire(sys,'Dividir_estados/2','Temperatura/1');
wire(sys,'Dividir_estados/3','q_registrada/1');
wire(sys,'Tw_real/1','Refrigerante/1');
signals={'Estados_c_T_q/1','Tw_real/1','Senales_control/1','Senales_control/3', ...
    'Senales_control/5','Retener_Tw/1','Senales_control/7','Control/1'};
for j=1:numel(signals)
    wire(sys,signals{j},sprintf('Datos/%d',j));
end
wire(sys,'Datos/1','Registro/1');
end

function block(sys,type,name,position,varargin)
add_block(['simulink/' type],[sys '/' name],'Position',position,varargin{:});
end

function mux(sys,name,position,n)
block(sys,'Signal Routing/Mux',name,position,'Inputs',num2str(n),'ShowName','off');
end

function demux(sys,name,position,n)
block(sys,'Signal Routing/Demux',name,position,'Outputs',n,'ShowName','off');
end

function equation(sys,name,position,func,parameters,inputSize,outputSize)
block(sys,'User-Defined Functions/Level-2 MATLAB S-Function',name,position, ...
    'FunctionName','rx_sfun_articulo','Parameters', ...
    sprintf('''%s'',%s,%d,%d',func,parameters,inputSize,outputSize));
end

function logger(sys,name,position,var)
block(sys,'Sinks/To Workspace',name,position,'VariableName',var, ...
    'SaveFormat','Timeseries','SampleTime','PArticulo.Sample');
end

function scope(sys,name,position,ports)
block(sys,'Sinks/Scope',name,position,'NumInputPorts',num2str(ports));
c=get_param([sys '/' name],'ScopeConfiguration');
c.AxesScaling='Auto';
c.TimeSpan='Auto';
c.ShowLegend=true;
if isprop(c,'LimitDataPoints'),c.LimitDataPoints=false;end
end

function wire(sys,from,to,name)
line=add_line(sys,from,to,'autorouting','on');
if nargin==4,set_param(line,'Name',name);end
end
