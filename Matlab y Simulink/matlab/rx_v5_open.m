function S=rx_v5_open(C,P)
assert(C.Timeout<P.Sample,'RX5:Budget','El presupuesto OPC debe ser menor que Ts.');
c=tcpclient('127.0.0.1',C.Port,'Timeout',C.RpcTimeout,'EnableTransferDelay',false);
configureTerminator(c,'LF');
S=struct('backend','python','client',c,'cfg',C);
try
    r=rx_rpc(c,struct('op','open','sample',P.Sample,'timeout',C.Timeout));
    assert(r.protocol==5 && r.input_length==48 && r.output_length==20 && ...
        strcmp(r.target,C.Target),'RX5:Contract','Servidor o version OPC distinta a la solicitada.');
catch ME
    rx_opc_close(S);
    rethrow(ME);
end
end
