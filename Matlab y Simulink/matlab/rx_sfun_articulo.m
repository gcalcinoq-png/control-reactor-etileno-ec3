function rx_sfun_articulo(block)
% Evalua una ecuacion MATLAB con los parametros del propio modelo Simulink.
block.NumDialogPrms=4;
block.NumInputPorts=1;
block.NumOutputPorts=1;
block.SetPreCompPortInfoToDefaults;
block.InputPort(1).Dimensions=block.DialogPrm(3).Data;
block.InputPort(1).DirectFeedthrough=true;
block.OutputPort(1).Dimensions=block.DialogPrm(4).Data;
block.SampleTimes=[-1 0];
block.RegBlockMethod('Outputs',@outputs);
end

function outputs(block)
f=block.DialogPrm(1).Data;
P=block.DialogPrm(2).Data;
block.OutputPort(1).Data=feval(f,block.InputPort(1).Data,P);
end
