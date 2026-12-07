function [t,r,T]=rx_validado_matlab()
% Integracion RK4 independiente de Simulink con entradas retenidas entre muestras.
P=rx_validado_parametros;
dt=P.Sample;
t=(0:dt:P.Stop)';
r=zeros(size(t));
T=zeros(numel(t),3);
X=repmat(P.x0,1,3);
reference=P.ref0;
states=repmat([P.InitialI;0;P.x0(2);0;P.Ueq;P.GainK],1,3);
modes=[3 4 5];
for k=1:numel(t)
    d=rx_articulo_escenario(t(k),P);
    r(k)=d(6);
    T(k,:)=X(2,:);
    refRhs=@(x) rx_ref_rhs([r(k);x],P);
    refDerivative=refRhs(reference);
    refData=[reference;refDerivative(2)];
    for j=1:3
        P.Mode=modes(j);
        [u,states(:,j)]=rx_validado_step([X(:,j);refData],states(:,j),P);
        assert(u(5)==0,'RXA:Control','Alarma en el calculo independiente de MATLAB.');
        if k<numel(t)
            tw=rx_articulo_refrigerante([X(:,j);u(1)],P);
            plant=@(x) rx_articulo_planta([x;tw;d(1:5)],P);
            X(:,j)=rk4(X(:,j),dt,plant);
        end
    end
    if k<numel(t),reference=rk4(reference,dt,refRhs);end
end
end

function next=rk4(x,dt,rhs)
a=rhs(x);
b=rhs(x+dt/2*a);
c=rhs(x+dt/2*b);
d=rhs(x+dt*c);
next=x+dt/6*(a+2*b+2*c+d);
end
