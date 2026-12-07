"""Puente TCP local <-> OPC UA. Solo atiende 127.0.0.1, un propietario de control.
No emula EtherNet/IP. En laboratorio, la pasarela OPC debe tener driver Logix.
Perder el cliente, cerrar o fallar deshabilita el ENSAYO VIRTUAL.
"""
import argparse,json,os,socket,socketserver,time,threading,sys
from pathlib import Path
from asyncua import ua
from asyncua.sync import Client
from st_runtime import checksum
import numpy as np

class Link:
    def __init__(self,cfg): self.cfg=cfg;self.client=None;self.timeout=.08;self.armed=False
    def good_value(self,node):
        dv=node.read_data_value();dv.StatusCode.check();return dv.Value.Value
    def close(self):
        if self.client:
            try:self.enable.write_value(False,ua.VariantType.Boolean)
            except Exception:pass
            try:self.client.disconnect()
            except Exception:pass
        self.client=None;self.armed=False
    def open(self,sample,timeout):
        c=self.cfg
        assert c['configured'] and c['endpoint'] and all(c['nodes'].values()),'Configurar endpoint y NodeIds reales.'
        if c['target']=='laboratorio':
            assert c.get('security_string'),'Configurar seguridad OPC UA para el laboratorio.'
        assert 0<timeout<sample and .02<=sample<=.5,'Presupuesto temporal invalido.'
        self.timeout=timeout;self.sample=sample
        self.client=Client(c['endpoint'],timeout=c.get('request_timeout_s',2))
        try:
            if c.get('security_string'):self.client.set_security_string(c['security_string'])
            user=os.environ.get(c.get('username_env','')) if c.get('username_env') else None
            password=os.environ.get(c.get('password_env','')) if c.get('password_env') else None
            if user:self.client.set_user(user)
            if password:self.client.set_password(password)
            self.client.connect()
            self.input=self.client.get_node(c['nodes']['input']);self.output=self.client.get_node(c['nodes']['output']);self.enable=self.client.get_node(c['nodes']['enable'])
            assert self.input.read_data_type_as_variant_type()==ua.VariantType.Float and self.output.read_data_type_as_variant_type()==ua.VariantType.Float,'Publicar los REAL Logix como arrays OPC UA Float de 32 bits.'
            assert self.enable.read_data_type_as_variant_type()==ua.VariantType.Boolean,'RX_Enable debe ser Boolean.'
            assert len(self.good_value(self.input))==48 and len(self.good_value(self.output))==20,'Arrays OPC de otro programa.'
            self.enable.write_value(False,ua.VariantType.Boolean)
            start=time.perf_counter()
            while True:
                reply=self.good_value(self.output)
                if len(reply)==20 and reply[0]==-1 and reply[-1]==-1 and reply[16]==5:break
                if time.perf_counter()-start>c.get('reset_timeout_s',3):raise TimeoutError('No se confirma reset RXA v5.')
                time.sleep(c.get('poll_s',.001))
            self.input.write_value(ua.Variant([-1.]*48,ua.VariantType.Float))
            self.armed=False # Preparado, sin habilitar durante la inicializacion de Simulink.
            return dict(protocol=5,input_length=48,output_length=20,target=c['target'])
        except Exception:self.close();raise
    def exchange(self,frame):
        assert self.client is not None,'Abrir enlace antes de enviar.'
        p=np.asarray(frame,np.float32)
        assert p.shape==(48,) and np.isfinite(p).all(),'Trama invalida.'
        assert abs(float(p[32])-self.sample)<1e-6,'El periodo de la trama no coincide con el enlace abierto.'
        assert p[42]==5 and p[43]==32705 and p[0]==p[-1] and np.array_equal(checksum(p[:45]),p[45:47]),'Contrato/checksum RX invalido.'
        t=time.perf_counter()
        self.input.write_value(ua.Variant(p.tolist(),ua.VariantType.Float))
        if not self.armed:
            assert p[0]==1 and p[1]==0,'El primer paquete debe iniciar en secuencia 1 y tiempo 0.'
            self.enable.write_value(True,ua.VariantType.Boolean);self.armed=True
        while True:
            v=np.asarray(self.good_value(self.output),np.float32)
            ready=v.shape==(20,) and np.isfinite(v).all() and v[0]==p[0] and v[-1]==p[0]
            if ready and v[16]==5 and np.array_equal(checksum(v[:17]),v[17:19]):
                if v[5]!=0:raise RuntimeError(f'Alarma PLC {int(v[5])}')
                return dict(reply=v.tolist(),opc_elapsed_s=time.perf_counter()-t,target=self.cfg['target'])
            if time.perf_counter()-t>self.timeout:raise TimeoutError('Sin respuesta RX valida dentro del periodo.')
            time.sleep(self.cfg.get('poll_s',.001))
    def dispatch(self,r):
        op=r.get('op')
        if op=='open':return self.open(float(r['sample']),float(r['timeout']))
        if op=='exchange':return self.exchange(r['frame'])
        if op=='close':self.close();return {}
        raise ValueError('Operacion no soportada.')

class Handler(socketserver.StreamRequestHandler):
    def handle(self):
        # Solo una sesion de escritura; un segundo cliente no resetea al primero.
        if not self.server.owner.acquire(False):
            self.wfile.write(b'{"ok":false,"error":"Ya hay un cliente de control activo."}\n');return
        self.request.setsockopt(socket.IPPROTO_TCP,socket.TCP_NODELAY,1)
        link=Link(self.server.cfg)
        try:
            while True:
                line=self.rfile.readline(32769)
                if not line:break
                if len(line)>32768:raise ValueError('Solicitud demasiado larga.')
                try:result=dict(ok=True,**link.dispatch(json.loads(line)))
                except Exception as e:
                    link.close();result=dict(ok=False,error=f'{type(e).__name__}: {e}')
                self.wfile.write((json.dumps(result,allow_nan=False)+'\n').encode());self.wfile.flush()
        finally:link.close();self.server.owner.release()

class Server(socketserver.ThreadingTCPServer):
    allow_reuse_address=True;daemon_threads=True

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--config',required=True);ap.add_argument('--port',type=int,default=48550);args=ap.parse_args()
    cfg=json.loads(Path(args.config).read_text(encoding='utf-8'))
    if not cfg['configured']:raise SystemExit('Completar config_laboratorio.json antes de iniciar el puente real.')
    with Server(('127.0.0.1',args.port),Handler) as srv:
        srv.cfg=cfg;srv.owner=threading.Lock()
        print(json.dumps(dict(bridge='ready',host='127.0.0.1',port=args.port,target=cfg['target'])),flush=True)
        srv.serve_forever(poll_interval=.05)
if __name__=='__main__':main()
