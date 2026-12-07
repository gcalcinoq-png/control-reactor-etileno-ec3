function P=rx_parametros(order)
% SI: mol/m3, K, W, s. Reduccion propuesta; no replica numerica del articulo.
if nargin<1,order=3;end
P.ModelOrder=order;P.Cf=100;P.C0=50;P.D=.001;P.Kr=.001;
P.Theta=9000/1.987; % Ea/R de tabla 2: 9000 cal/mol, 1.987 cal/(mol K)
P.Tr=360;P.Activity=1;P.Vg=5;P.Hr=1e5;P.Cth=1e6;
P.Beta=P.Hr*P.Vg/P.Cth;P.Ell=.0002;P.Tf=330;
P.TauQ=360; % s, tabla 2. No se acorta para que termine de regular en 10 s.
P.Rho=.8*5.670374419e-8/P.Cth;P.Ta=300; % radiacion didactica: area 1 m2
if order==2,P.D=0;else,P.Rho=0;end
P.Ref=360;P.Ceq=P.C0;
P.Ueq=P.Cth*(P.Beta*P.Kr*P.Ceq-P.Ell*(P.Ref-P.Tf)-P.Rho*(P.Ref^4-P.Ta^4));
P.x0=[P.Ceq;P.Ref;P.Ueq];P.ref0=[P.Ref;0];
P.Lambda=.005;P.GainK=1e-5;P.Phi=.001;
P.K1=.005;P.K2=.01;P.Omega=.005;
% PID nominal por colocacion de polos del modelo termico local.
A=P.Beta*P.Ceq*P.Kr*P.Theta/P.Ref^2-P.Ell-4*P.Rho*P.Ref^3;
w=.005;P.Kd=3*P.TauQ*w-1+P.TauQ*A;
P.Kp=A+3*P.TauQ*w^2;P.Ki=P.TauQ*w^3;
P.DerivTau=10;P.Umin=0;P.Umax=80000;P.Imax=30000;
P.Tmin=290;P.Tmax=400;P.Cmax=500;P.Qmax=100000;
P.Sample=.2;P.Step=.05;P.Task=.01;P.Watchdog=.8;
P.Stop=10;P.Mode=5;P.Scenario=0;P.RealClock=true;P.UseOPC=false;P.InitialI=0;
P.RefOmega=.008;P.RefZeta=1;P.PlantCoolingFactor=1;
P.Protocol=4;P.Signature=32704;
P.HXconductance=P.Ueq/(P.Ref-330); % solo temperatura equivalente, W/K
% 0 fijo, 1 SMI fijo, 2 backstepping, 3 PID, 4 SMC, 5 SMI adaptativo.
end
