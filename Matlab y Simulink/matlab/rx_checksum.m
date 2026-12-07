function sums=rx_checksum(values)
% Fletcher sobre dos palabras de 16 bits de cada REAL; no es autenticacion.
bits=typecast(single(values(:)),'uint32'); a=0; b=0;
for j=1:numel(bits)
 for v=[double(bitand(bits(j),uint32(65535))),double(bitshift(bits(j),-16))]
  a=mod(a+v,65521); b=mod(b+a,65521);
 end
end
sums=single([a;b]);
end
