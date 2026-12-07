function d=rx_articulo_escenario(t,P)
% Perfil de comparacion, en tiempo simulado. d=[a;Cf;Tf;Fg/Fg0;dTw;rCmd].
if isfield(P.Article,'Demo10') && P.Article.Demo10
    d=[P.Activity;P.Cf;P.Tf;1;5*(t>=2);P.Ref+1*(t>=5)];
    return
end
h=t/3600;
a=P.Activity*(1-.20*(h>=6 && h<8)+.20*(h>=14 && h<16));
cf=P.Cf*(1+.15*sin(2*pi*h/17.5));
% Seccion 4.4: actividad y concentracion de entrada. Gas y servicio nominales.
% La consigna sigue los cuatro instantes que se leen en la Figura 9a.
fg=1;
dtw=0;
r=P.Ref+5*(h>=2 && h<5)-5*(h>=10 && h<13);
d=[a;cf;P.Tf;fg;dtw;r];
end
