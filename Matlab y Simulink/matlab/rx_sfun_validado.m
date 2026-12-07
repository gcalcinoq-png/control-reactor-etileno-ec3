function rx_sfun_validado(block)
% Un calculo por muestra. El retenedor explicito fija Tw entre muestras.
block.NumDialogPrms=2;
block.NumInputPorts=1; block.NumOutputPorts=1;
block.SetPreCompPortInfoToDefaults;
block.InputPort(1).Dimensions=7;
block.InputPort(1).DirectFeedthrough=true;
block.OutputPort(1).Dimensions=18;
P=block.DialogPrm(1).Data;
block.SampleTimes=[P.Sample 0];
block.SimStateCompliance='HasNoSimState';
block.RegBlockMethod('Start',@start);
block.RegBlockMethod('Outputs',@output);
block.RegBlockMethod('Terminate',@finish);
end

function start(block)
P=block.DialogPrm(1).Data;
S=struct('state',[P.InitialI;0;P.x0(2);0;P.Ueq;P.GainK], ...
    'last',-inf,'seq',0,'opc',[],'clock',[],'value',zeros(18,1));
if P.UseOPC,S.opc=rx_v5_open(block.DialogPrm(2).Data,P);end
set_param(block.BlockHandle,'UserData',S);
end

function output(block)
P=block.DialogPrm(1).Data;
z=double(block.InputPort(1).Data); t=z(7);
S=get_param(block.BlockHandle,'UserData');
if t~=S.last
    if ~isempty(S.clock)
        elapsed=toc(S.clock);
        while P.RealClock && elapsed<t
            pause(min(.002,t-elapsed)); elapsed=toc(S.clock);
        end
    end
    S.seq=S.seq+1;
    try
        if P.UseOPC
            [v,rtt]=rx_v5_exchange(S.opc,rx_v5_frame(z(1:6),t,S.seq,P));
            diagnostics=nan(7,1); % Puntos de auditoria disponibles en modo local.
        else
            [v,S.state,diagnostics]=rx_validado_step(z(1:6),S.state,P);
            rtt=0;
        end
        assert(v(5)==0 && v(1)>=P.Umin && v(1)<=P.Umax,'RX5:Command','Mando o alarma RXA.');
    catch ME
        rx_opc_close(S.opc); S.opc=[];
        set_param(block.BlockHandle,'UserData',S); rethrow(ME);
    end
    % Primer acuse como origen: arranque, importacion y primer RTT se separan.
    if isempty(S.clock),S.clock=tic;end
    wall=toc(S.clock);
    lag=0;
    if P.RealClock,lag=max(0,wall-t);end
    S.value=[v;diagnostics;wall;lag;rtt]; S.last=t;
    set_param(block.BlockHandle,'UserData',S);
end
block.OutputPort(1).Data=S.value;
end

function finish(block)
S=get_param(block.BlockHandle,'UserData');
if isstruct(S),rx_opc_close(S.opc);end
set_param(block.BlockHandle,'UserData',[]);
end
