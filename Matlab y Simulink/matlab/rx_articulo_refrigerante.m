function tw=rx_articulo_refrigerante(z,P)
% z=[c;T;q;u]. Inversion nominal de Qss, compartida por los controladores.
tw=z(2)-z(4)/rx_hx_articulo(z(1),1,P);
tw=min(P.Article.TwMax,max(P.Article.TwMin,tw));
end
