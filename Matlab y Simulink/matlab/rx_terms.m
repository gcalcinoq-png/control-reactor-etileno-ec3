function [fc,g,k,gc,gt]=rx_terms(x,P)
c=x(1);T=x(2);k=P.Kr*exp(P.Theta*(1/P.Tr-1/T));
if P.D==0,fc=0;else,fc=P.D*(P.Cf-c)-P.Activity*k*c;end
g=P.Beta*P.Activity*k*c-P.Ell*(T-P.Tf)-P.Rho*(T^4-P.Ta^4);
gc=P.Beta*P.Activity*k;
gt=P.Beta*P.Activity*c*k*P.Theta/T^2-P.Ell-4*P.Rho*T^3;
if isfield(P,'Article')
    polymer=P.Article.Polymer;
    rate=P.Activity*k*c;
    g=g-polymer*rate*(T-P.Tr);
    gc=gc-polymer*P.Activity*k*(T-P.Tr);
    gt=gt-polymer*rate*(1+(T-P.Tr)*P.Theta/T^2);
end
end
