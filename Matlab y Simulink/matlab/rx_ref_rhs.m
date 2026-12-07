function dz=rx_ref_rhs(z,P)
% z=[r_cmd;r;rd]. La ley necesita rd y rdd; se evita derivar un escalon ideal.
dz=[z(3);P.RefOmega^2*(z(1)-z(2))-2*P.RefZeta*P.RefOmega*z(3)];
if isfield(P,'Review')
    dz(2)=min(P.Review.RefAccUp,max(-P.Review.RefAccDown,dz(2)));
end
end
