function G=rx_hx_articulo(c,gasFactor,P)
% Ecuaciones 1-5: Qss=G*(T-Tw), G en W/K y temperaturas en K.
A=P.Article;
Cp=(c*A.CpM+A.Ci*A.CpI)/(c+A.Ci);
Cg=gasFactor*A.Fg*Cp;
Cw=A.Fw*A.Cpw;
eta=Cg/Cw;
gamma=A.UA*(1/Cg+1/Cw);
assert(c>=0 && eta>1,'RXA:ExchangerDomain','El intercambiador requiere concentracion positiva y Cg/Cw > 1.');
G=Cg*(-expm1(-gamma))/(eta-exp(-gamma));
end
