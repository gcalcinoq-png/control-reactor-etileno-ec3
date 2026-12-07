function dx=rx_articulo_planta(z,P)
% z=[c;T;q;TwCmd;a;Cf;Tf;Fg/Fg0;dTw].
P.Activity=z(5); P.Cf=z(6); P.Tf=z(7);
[dc,g]=rx_terms(z(1:3),P);
tw=z(4)+z(9);
qss=max(0,rx_hx_articulo(z(1),z(8),P)*(z(2)-tw));
dx=[dc;g-z(3)/P.Cth;(qss-z(3))/P.TauQ];
end
