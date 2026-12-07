function P=rx_validado_parametros()
P=rx_articulo_parametros;
P.Protocol=5;
P.Signature=32705;
% Reserva del 20 % de la autoridad nominal para correcciones de seguimiento.
twLimit=min(P.Umax,rx_hx_articulo(P.x0(1),1,P)*(P.Ref-P.Article.TwMin));
b=1/(P.TauQ*P.Cth);
P.Review.RefAccUp=.8*b*(P.Ueq-P.Umin);
P.Review.RefAccDown=.8*b*(twLimit-P.Ueq);
end
