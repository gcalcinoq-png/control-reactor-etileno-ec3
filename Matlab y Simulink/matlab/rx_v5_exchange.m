function [out,rtt]=rx_v5_exchange(S,packet)
clock=tic;
r=rx_rpc(S.client,struct('op','exchange','frame',double(packet(:).')));
v=single(r.reply(:)); rtt=toc(clock);
assert(numel(v)==20 && all(isfinite(v)) && v(1)==packet(1) && ...
    v(20)==packet(1) && v(17)==5,'RX5:Seq','Secuencia o version incorrecta.');
assert(isequal(v(18:19),rx_checksum(v(1:17))),'RX5:Checksum','Respuesta OPC alterada.');
assert(v(11)==packet(9) && v(12)==packet(2) && isequal(v(14:16),packet(3:5)) && ...
    v(6)==0,'RX5:Echo','Alarma o acuse de otras mediciones.');
% El primer intercambio de preparacion no pertenece al tramo de 10 s.
if packet(1)>1 && (~isfield(S.cfg,'Initialization') || ~S.cfg.Initialization)
    assert(rtt<=S.cfg.Timeout,'RX5:Deadline','RTT de %.4f s excede presupuesto %.3f s: muestra %g, t=%.3f s.',rtt,S.cfg.Timeout,packet(1),packet(2));
end
out=double(v(2:9));
end
