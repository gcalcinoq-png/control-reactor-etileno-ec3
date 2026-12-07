function answer=rx_rpc(client,request)
% JSON delimitado por LF sobre TCP LOCAL. OPC UA lo realiza bridge_opcua.py.
writeline(client,jsonencode(request));
answer=jsondecode(char(readline(client)));
assert(isfield(answer,'ok') && answer.ok,'RX:Bridge','Puente OPC: %s',jsonencode(answer));
end
