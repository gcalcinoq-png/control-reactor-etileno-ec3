function metricas=rx_validado_resultados(runModel,show)
if nargin<1,runModel=true;end
if nargin<2,show=true;end
folder=fileparts(mfilename('fullpath'));
result=fullfile(folder,'..','resultados');
mdl='REACTOR_DE_POLIMERIZACION_DE_ETILENO';
file=fullfile(result,'ejecucion_validada.mat');
if runModel
    if ~isfile(fullfile(folder,[mdl '.slx'])),rx_crear_validado;end
    load_system(fullfile(folder,[mdl '.slx']));
    if show
        open_system(mdl);
        open_system([mdl '/Temperatura_K']);
        open_system([mdl '/Superficies_K_s']);
    end
    clock=tic; out=sim(mdl); elapsed=toc(clock);
    [tMat,rMat,TMat]=rx_validado_matlab;
    assert(isequal(tMat,out.perfil_articulo.Time(:)) && isequal(rMat,out.perfil_articulo.Data(:,6)));
    delta=max(abs(TMat-[out.datos_PID.Data(:,2),out.datos_SMC.Data(:,2),out.datos_AISMC.Data(:,2)]),[],'all');
    assert(delta<1e-6,'RX5:Equivalence','Integradores MATLAB y Simulink difieren.');
    save(file,'out','elapsed','delta');
else
    data=load(file,'out','elapsed','delta'); out=data.out; elapsed=data.elapsed; delta=data.delta;
end
t=out.perfil_articulo.Time(:); h=t/3600;
d=out.perfil_articulo.Data; r=d(:,6);
rSoft=out.referencia_control.Data;
Y=cat(3,out.datos_PID.Data,out.datos_SMC.Data,out.datos_AISMC.Data);
assert(size(Y,2)==27 && numel(t)==12961 && t(end)==64800 && all(isfinite(Y(:))));
col=@(n) reshape(Y(:,n,:),numel(t),3);
T=col(2); q=col(3); Tw=col(4); u=col(5); s=col(6); K=col(7);
TwCmd=col(8); raw=col(18); ueq=col(19); urob=col(20); lo=col(21); hi=col(22);
holdI=col(23); holdK=col(24);
assert(all(u>=lo-1e-7 & u<=hi+1e-7,'all') && max(abs(raw-ueq-urob),[],'all')<1e-7);
assert(all(TwCmd>=280-1e-8 & TwCmd<=380+1e-8,'all'));
assert(all(holdK(:,1:2)==0,'all') && all(K(:,3)>=1e-5-1e-12 & K(:,3)<=2e-4+1e-12));
labels=["PID";"SMC";"AISMC"];
E=T-r; Esoft=T-rSoft(:,1);
duration=t(end)-t(1);
IAE=trapz(t,abs(E),1);
saturated=abs(raw-u)>1e-5;
metricas=table(labels,IAE'/duration,sqrt(trapz(t,E.^2,1)'/duration),IAE'/3600, ...
    max(abs(E),[],1)',trapz(t,abs(Esoft),1)'/duration, ...
    sum(abs(diff(TwCmd,1,1)),1)',sum(saturated(1:end-1,:),1)'*5, ...
    sum(holdI(1:end-1,:),1)'*5,sum(holdK(1:end-1,:),1)'*5, ...
    'VariableNames',{'Controlador','MAE_K','RMSE_K','IAE_K_h','Max_abs_K','MAE_ref_suave_K', ...
    'Variacion_Tw_K','Saturacion_s','Integral_limitada_s','Adaptacion_limitada_s'});
events=[find(diff(r)~=0)+1;numel(t)+1]; rows=cell(0,7);
for j=1:numel(labels)
    for event=1:numel(events)-1
        a=events(event); z=events(event+1)-1;
        reference=r(a);
        step=r(a)-r(a-1);
        v=T(a:z,j);
        peak=max(0,max(sign(step)*(v-reference)));
        far=find(abs(v-reference)>.02*abs(step),1,'last');
        settled=NaN;
        if isempty(far),settled=0;elseif far<numel(v),settled=t(a+far)-t(a);end
        rows(end+1,:)={char(labels(j)),h(a),step,peak,100*peak/abs(step),settled, ...
            double(isfinite(settled))}; %#ok<AGROW>
    end
end
transients=cell2table(rows,'VariableNames',{'Controlador','Cambio_h','Escalon_K','Sobreimpulso_K', ...
    'Sobreimpulso_pct','Establecimiento_s','Se_establece'});
writetable(metricas,fullfile(result,'metricas_18h.csv'));
writetable(transients,fullfile(result,'transitorios_18h.csv'));
vars=table(t,r,rSoft(:,1),rSoft(:,2),rSoft(:,3),d(:,1),d(:,2),d(:,3),d(:,4),d(:,5), ...
    'VariableNames',{'Tiempo_s','Consigna_K','r_K','rd_K_s','rdd_K_s2','Actividad','Cf_mol_m3','Tf_K','FactorFg','CambioTw_K'});
signals=cat(3,T,E,Tw,q,u,s,K,raw,ueq,urob,lo,hi,holdI,holdK,TwCmd,col(1),col(13),col(15));
names=["T_K","e_cons_K","Tw_K","q_W","u_W","s_K_s","K_K_s2","u_raw_W","u_eq_W","u_rob_W", ...
    "u_min_W","u_max_W","integral_limitada","adaptacion_limitada","Tw_cmd_K","c_mol_m3","I_K_s","vfil_K_s"];
for j=1:numel(labels)
    for k=1:numel(names)
        vars.(labels(j)+"_"+names(k))=signals(:,j,k);
    end
end
writetable(vars,fullfile(result,'senales_18h.csv'));
status=table(elapsed,delta,max(K(:,3)),max(abs(rSoft(:,3))), ...
    'VariableNames',{'Duracion_ejecucion_s','Diferencia_MATLAB_Simulink_K', ...
    'Kmax_AISMC_actual','Max_abs_rdd_K_s2'});
writetable(status,fullfile(result,'verificacion_A.csv'));
if show,visible='on';else,visible='off';end
clr=[.06 .42 .72;.83 .33 .10;.06 .53 .31];
f=figure('Visible',visible,'Color','w','Position',[70 80 1130 785],'Name','Seguimiento y refrigeracion');
tiles=tiledlayout(f,3,2,'TileSpacing','compact','Padding','compact');
nexttile(tiles); stairs(h,r,'k--','DisplayName','Consigna'); hold on;
plot(h,rSoft(:,1),'Color',[.45 .45 .45],'LineStyle',':','DisplayName','Referencia suave');
three(h,T,clr); title('Temperatura del reactor'); ylabel('K'); legend('Location','best','NumColumns',2);
nexttile(tiles); three(h,E,clr); title('Error respecto a consigna'); ylabel('K');
nexttile(tiles); three(h,Tw,clr); title('Agua de entrada'); ylabel('K');
nexttile(tiles); three(h,q/1000,clr); title('Potencia efectiva'); ylabel('kW');
nexttile(tiles); three(h,u/1000,clr); title('Potencia solicitada limitada'); ylabel('kW');
nexttile(tiles); three(h,cumtrapz(h,abs(E)),clr); title('Error absoluto acumulado'); ylabel('K·h');
saveplot(f,result,'seguimiento_refrigeracion',show);
f=figure('Visible',visible,'Color','w','Position',[70 80 1130 785],'Name','Diagnostico de modos deslizantes');
tiles=tiledlayout(f,3,2,'TileSpacing','compact','Padding','compact');
nexttile(tiles); plot(h,s(:,2),'Color',clr(2,:)); grid on; hold on; band(h);
title('Superficie SMC'); ylabel('K/s');
nexttile(tiles); plot(h,s(:,3),'Color',clr(3,:)); grid on; hold on; band(h);
title('Superficie AISMC'); ylabel('K/s');
nexttile(tiles); plot(h,K(:,3)*1e6,'Color',clr(3,:)); grid on;
title('Ganancia adaptativa'); ylabel('10^{-6} K/s²');
nexttile(tiles); stairs(h,100*(d(:,1)-1),'Color',[.62 .32 .11]); hold on;
plot(h,d(:,2)-100,'Color',clr(1,:)); grid on; legend('Actividad','Concentración entrada','Location','best');
title('Perturbaciones respecto al nominal'); ylabel('%');
nexttile(tiles); plot(h,raw(:,2)/1000,'Color',[.5 .5 .5]); hold on; plot(h,u(:,2)/1000,'Color',clr(2,:)); grid on;
legend('Sin límite','Aplicada al convertidor','Location','best'); title('Mando SMC antes y después de limitar'); ylabel('kW');
nexttile(tiles); stairs(h,holdI(:,3),'Color',clr(1,:)); hold on; stairs(h,holdK(:,3)*.8,'Color',clr(3,:)); grid on;
legend('Integral limitada','Adaptación inhibida','Location','best'); title('Protecciones AISMC activas'); ylabel('Indicador');
saveplot(f,result,'diagnostico_smc',show);
f=figure('Visible',visible,'Color','w','Position',[70 80 1130 785],'Name','Comparacion de indicadores');
tiles=tiledlayout(f,2,2,'TileSpacing','compact','Padding','compact');
data={metricas.MAE_K,metricas.RMSE_K,metricas.IAE_K_h,metricas.Variacion_Tw_K};
titles={'Error absoluto medio: menor es mejor','RMSE: menor es mejor','Error acumulado: menor es mejor','Cambios del mando de agua: menor es mas suave'};
units={'K','K','K.h','K acumulados'};
for j=1:4
    nexttile(tiles); b=bar(categorical(labels,labels),data{j},'FaceColor','flat');
    b.CData=clr; grid on; title(titles{j}); ylabel(units{j});
    text(1:3,data{j},compose('%.4g',data{j}),'HorizontalAlignment','center','VerticalAlignment','bottom');
    ylim([0 max(data{j})*1.2]);
end
exportgraphics(f,fullfile(result,'comparacion_indicadores.png'),'Resolution',180);
savefig(f,fullfile(result,'comparacion_indicadores.fig'));
if ~show,close(f);end
end

function three(h,M,clr)
labels={'PID','SMC','AISMC'};
hold on;
for j=1:3
    plot(h,M(:,j),'Color',clr(j,:),'LineWidth',1.1,'DisplayName',labels{j});
end
grid on;
end

function band(h)
plot([h(1) h(end)],[.001 .001],'k:'); plot([h(1) h(end)],[-.001 -.001],'k:');
end

function saveplot(f,folder,name,show)
ax=findall(f,'Type','axes');
for j=1:numel(ax)
    xlim(ax(j),[0 18]); xlabel(ax(j),'Tiempo simulado (h)');
end
exportgraphics(f,fullfile(folder,[name '.png']),'Resolution',180);
savefig(f,fullfile(folder,[name '.fig']));
if ~show,close(f);end
end
