function [out,next,d]=rx_validado_step(w,state,P)
% out=[u,e,s,I,alarma,vfil,Fhat,K]. d=[raw,ueq,urob,lo,hi,holdI,holdK].
% state=[I;vfil;Tprev;iniciado;uprev;K]. W, K, s y mol/m3 en SI.
c=w(1); T=w(2); q=w(3); r=w(4); rd=w(5); rdd=w(6);
I=state(1); v=state(2); K=state(6);
dt=P.Sample;
assert(all(isfinite([w(:);state(:)])) && c>=0 && c<=P.Cmax && ...
    T>=P.Tmin && T<=P.Tmax && r>=P.Tmin && r<=P.Tmax && q>=0 && q<=P.Qmax, ...
    'RX5:Input','Estado o referencia fuera del dominio validado.');
if state(4)
    alpha=exp(-dt/P.DerivTau);
    v=alpha*v+(1-alpha)*(T-state(3))/dt;
end
[fc,~,~,gc,gt]=rx_terms(w(1:3),P);
Fhat=gc*fc+gt*v+q/(P.TauQ*P.Cth);
b=1/(P.TauQ*P.Cth);
G=rx_hx_articulo(c,1,P);
lo=max(P.Umin,G*(T-P.Article.TwMax));
hi=min(P.Umax,G*(T-P.Article.TwMin));
assert(lo<=hi,'RX5:Authority','Interseccion de limites vacia.');
e=T-r; ed=v-rd;
gamma=0; gain=P.GainK;
if P.Mode==5
    gamma=P.Article.Gamma;
    gain=K;
elseif P.Mode==4
    gain=P.Article.SmcGain;
end
s=ed+P.Lambda*e+gamma*I;
if P.Mode==3
    ueq=P.Ueq+P.Cth*(P.Kp*e+P.Ki*I+P.Kd*ed);
    urob=0;
else
    ueq=(Fhat-rdd+P.Lambda*ed+gamma*e)/b;
    urob=gain*clip(s/P.Phi,-1,1)/b;
end
trial=ueq+urob;
holdI=P.Mode~=4 && ((trial>=hi && e>0) || (trial<=lo && e<0));
Inew=I;
if P.Mode~=4 && ~holdI
    Inew=clip(I+dt*e,-P.Imax,P.Imax);
end
if P.Mode==5
    % El termino equivalente usa la derivada DISCRETA efectiva de I.
    ueq=ueq+gamma*((Inew-I)/dt-e)/b;
end
holdI=holdI || (P.Mode~=4 && abs(Inew-I-dt*e)>1e-8);
raw=ueq+urob;
u=clip(raw,lo,hi);
holdK=P.Mode==5 && ((raw>=hi && s>0) || (raw<=lo && s<0));
Knew=K;
if P.Mode==5
    excess=max(0,max(abs(e)/P.Article.AdaptE,abs(ed)/P.Article.AdaptEd)-1);
    increase=P.Article.AdaptUp*excess;
    if holdK,increase=0;end
    Knew=clip(K+dt*(increase-P.Article.AdaptLeak*(K-P.GainK)), ...
        P.GainK,P.Article.AdaptMax);
end
assert(all(isfinite([u raw s Knew])),'RX5:Compute','Salida numerica no valida.');
out=[u;e;s;I;0;v;Fhat;gain];
d=[raw;ueq;urob;lo;hi;double(holdI);double(holdK)];
next=[Inew;v;T;1;u;Knew];
end

function z=clip(x,lo,hi)
z=min(hi,max(lo,x));
end
