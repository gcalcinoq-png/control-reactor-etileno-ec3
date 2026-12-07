function report=rx_validado_10s(target,mode,show)
% target "local" (servidor OPC ejecuta ST), "laboratorio" o "matlab".
if nargin<1,target="local";end
if nargin<2,mode=5;end
if nargin<3,show=true;end
assert(ismember(target,["local","laboratorio","matlab"]) && ismember(mode,[4 5]));
totalClock=tic;
folder=fileparts(mfilename('fullpath'));
results=fullfile(folder,'..','resultados');
mdl=rx_crear_demo10(target,mode);
ws=get_param(mdl,'ModelWorkspace');P=getVariable(ws,'PArticulo');
names={'PID','SMC','AISMC'};
% Preparar compilacion y visores antes del tramo medido.
warm=Simulink.SimulationInput(mdl);
warm=warm.setModelParameter('StopTime','0.4');
if target~="matlab"
    Cw=getVariable(ws,'OPCArticulo');Cw.Initialization=true;Cw.RpcTimeout=2;
    warm=warm.setVariable('OPCArticulo',Cw,'Workspace',mdl);
    warm=warm.setModelParameter('StopTime','0');
end
sim(warm);
drawnow; pause(.3);
out=sim(mdl);
elapsed=toc(totalClock);
record=out.get(['datos_' names{mode-2}]);
data=record.Data; t=record.Time(:);
ref=out.referencia_control.Data;
wall=data(:,25); lag=data(:,26); rtt=data(:,27);
P.Mode=mode;
state=[P.InitialI;0;P.x0(2);0;P.Ueq;P.GainK];
uMat=zeros(size(t)); KMat=uMat;
for k=1:numel(t)
    [val,state]=rx_validado_step([data(k,1:3),ref(k,:)],state,P);
    uMat(k)=val(1); KMat(k)=val(8);
end
expected=1+round(P.Stop/P.Sample);
missing=expected-numel(t);
assert(missing==0 && max(abs(t-(0:P.Sample:P.Stop)'))<1e-9,'RX5:Sequence','Perdida o fecha de muestra incorrecta.');
assert(all(data(:,14)==0),'RX5:Clock','Alarma en el control.');
delta=max(abs(data(:,5)-uMat));
assert(delta<max(50,.003*P.Umax),'RX5:Parity','Mando ST difiere del calculo MATLAB.');
idx=sprintf('%s_m%d',target,mode);
log=table(t,wall,lag,rtt,[NaN;diff(wall)],data(:,1),data(:,2),data(:,3), ...
    data(:,4),data(:,5),uMat,data(:,6),data(:,7),KMat,data(:,14), ...
    'VariableNames',{'t_s','Reloj_s','Retraso_s','RTT_s','Periodo_efectivo_s','c_mol_m3','T_K','q_W', ...
    'Tw_K','u_W','u_MATLAB_W','s_K_s','K_K_s2','K_MATLAB_K_s2','Alarma'});
writetable(log,fullfile(results,['muestras_B_' idx '.csv']));
report=table(string(target),mode,t(end),wall(end),elapsed,P.Sample,median(diff(wall)), ...
    min(diff(wall)),max(diff(wall)),max(lag),mean(rtt(2:end)),max(rtt(2:end)),numel(t),missing,delta,rtt(1), ...
    'VariableNames',{'Destino','Modo','Simulado_s','Reloj_s','Llamada_completa_s','Ts_s','Periodo_mediano_s', ...
    'Periodo_min_s','Periodo_max_s','Retraso_max_s','RTT_prom_s','RTT_max_s','Acuses','Perdidas','Delta_u_max_W','RTT_arranque_s'});
writetable(report,fullfile(results,['verificacion_B_' idx '.csv']));
assert(abs(wall(end)-10)<.5,'RX5:Clock','El registro conserva la desviacion del reloj; repetir sin cargar la PC.');
if show,open_system(mdl);open_system([mdl '/Temperatura_K']);end
if show,visible='on';else,visible='off';end
f=figure('Visible',visible,'Color','w','Position',[70 80 1130 785],'Name','Prueba real de 10 segundos');
tiles=tiledlayout(f,2,2,'TileSpacing','compact','Padding','compact');
nexttile(tiles);plot(t,t,'k--',t,wall,'b','LineWidth',1.4);grid on;
xlabel('Tiempo simulado (s)');ylabel('Reloj medido (s)');legend('Ideal 1:1','Medido','Location','northwest');
title(sprintf('10 s simulados / %.3f s de reloj',wall(end)));
nexttile(tiles);plot(t,data(:,2)-P.Ref,'b',t,ref(:,1)-P.Ref,'g','LineWidth',1.4);grid on;
xlabel('Tiempo simulado (s)');ylabel('Variacion respecto a 360 K');legend('Reactor','Referencia suave','Location','northwest');
title('Respuesta termica inicial (ampliada)');
nexttile(tiles);stairs(t,5*(t>=2),'r','LineWidth',1.4);hold on;stairs(t,1*(t>=5),'k--','LineWidth',1.4);grid on;
xlabel('Tiempo simulado (s)');ylabel('Cambio (K)');legend('Agua de entrada +5 K','Consigna +1 K','Location','best');
title('Eventos en 2 s y 5 s');
nexttile(tiles);plot(t,data(:,5)/1000,'b',t,data(:,3)/1000,'r','LineWidth',1.4);grid on;
xlabel('Tiempo simulado (s)');ylabel('kW');legend('Enfriamiento solicitado','Enfriamiento efectivo','Location','best');
title(sprintf('%d muestras / %d perdidas | %s',numel(t),missing,target));
savefig(f,fullfile(results,['prueba_10s_' idx '.fig']));
exportgraphics(f,fullfile(results,['prueba_10s_' idx '.png']),'Resolution',180);
save(fullfile(results,['ejecucion_10s_' idx '.mat']),'out','report');
if ~show,close(f);end
fprintf('Prueba 10 s: %.3f s simulados, %.3f s reloj, %d muestras, %d perdidas.\n',t(end),wall(end),numel(t),missing);
end
