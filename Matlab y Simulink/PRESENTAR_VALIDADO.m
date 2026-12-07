% Abre el SLX y resultados de la prueba A ya ejecutada.
rxRoot=fileparts(mfilename('fullpath'));
addpath(fullfile(rxRoot,'matlab'),'-begin');
open_system(fullfile(rxRoot,'matlab','REACTOR_DE_POLIMERIZACION_DE_ETILENO.slx'));
results=fullfile(rxRoot,'resultados');
openfig(fullfile(results,'seguimiento_refrigeracion.fig'),'new');
openfig(fullfile(results,'diagnostico_smc.fig'),'new');
openfig(fullfile(results,'comparacion_indicadores.fig'),'new');
values=readtable(fullfile(results,'senales_18h.csv'));
series={timeseries(values.Consigna_K,values.Tiempo_s,'Name','Consigna'), ...
    timeseries(values.PID_T_K,values.Tiempo_s,'Name','PID'), ...
    timeseries(values.SMC_T_K,values.Tiempo_s,'Name','SMC'), ...
    timeseries(values.AISMC_T_K,values.Tiempo_s,'Name','AISMC')};
[~,~,ids]=Simulink.sdi.createRun('Reactor auditado | prueba A','vars',series{:});
for id=ids(:).'
    signal=Simulink.sdi.getSignal(id);
    signal.Checked=true;
end
Simulink.sdi.view;
rx_resumen_grupo2(readtable(fullfile(results,'metricas_18h.csv')));
