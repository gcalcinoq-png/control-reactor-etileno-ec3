function rx_opc_close(S)
if ~isstruct(S),return,end
if isfield(S,'backend') && strcmp(S.backend,'python')
 try, rx_rpc(S.client,struct('op','close')); catch, end
elseif isfield(S,'ua')
 try, writeValue(S.ua,S.nodes(3),false); catch, end
 try, disconnect(S.ua); catch, end
end
end
