function P=rx_articulo_parametros()
% Comparacion local en SI. Planta reducida inspirada en las ecuaciones 1-19.
P=rx_parametros(3);
P.Stop=18*3600;
P.Step=5;
P.Sample=5;
P.Watchdog=20;
P.RealClock=false;
P.UseOPC=false;
P.Lambda=.010;
P.Umax=65000;
P.Article=struct( ...
    'Fg',80,'CpM',46,'CpI',29,'Ci',50,'Fw',.4,'Cpw',4180,'UA',1200, ...
    'TwMin',280,'TwMax',380,'Polymer',P.Vg*.02805*1800/P.Cth, ...
    'Gamma',2.5e-5,'SmcGain',4e-5,'AdaptE',.25,'AdaptEd',.001, ...
    'AdaptUp',3e-7,'AdaptLeak',.001,'AdaptMax',20*P.GainK);
end
