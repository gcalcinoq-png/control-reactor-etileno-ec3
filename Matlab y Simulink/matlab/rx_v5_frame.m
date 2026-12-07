function packet=rx_v5_frame(w,t,seq,P)
A=P.Article;
gain=P.GainK;
if P.Mode==4,gain=A.SmcGain;end
G=rx_hx_articulo(w(1),1,P);
packet=single([seq;t;w(:);P.Mode;A.TwMin;P.D;P.Cf;P.Kr;P.Theta;P.Tr;A.TwMax; ...
    P.Beta;P.Ell;P.Tf;P.Cth;P.TauQ;P.Lambda;gain;P.Phi;A.Gamma;A.Polymer; ...
    A.AdaptE;A.AdaptEd;A.AdaptUp;A.AdaptLeak;P.Umin;P.Umax;P.Sample;P.Imax; ...
    P.DerivTau;P.Tmin;P.Tmax;P.Cmax;P.Qmax;P.Watchdog;P.InitialI;A.AdaptMax; ...
    P.Protocol;P.Signature;G;0;0;seq]);
assert(P.Activity==1 && ismember(P.Mode,[4 5]),'RX5:Mode','Contrato para actividad nominal 1 y SMC/AISMC.');
assert(numel(packet)==48 && all(isfinite(packet)) && seq<=10000000,'RX5:Frame','Trama RXA invalida.');
packet(46:47)=rx_checksum(packet(1:45));
end
