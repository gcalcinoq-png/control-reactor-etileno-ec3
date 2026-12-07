"""Monitor OPC UA de SOLO LECTURA para la demostracion (no SCADA industrial).
No modifica consigna, permisos ni mando. Muestra datos efectivamente leidos.
"""
import argparse,json,threading,time,collections,logging,os
from pathlib import Path
from http.server import ThreadingHTTPServer,BaseHTTPRequestHandler
from asyncua.sync import Client
from st_runtime import checksum
import numpy as np

state={'target':'','connected':False,'message':'Conectando','history':[]};lock=threading.Lock()

def acquire(cfg):
    global state
    history=collections.deque(maxlen=1600);lastseq=-1;lasttime=-1;lastchange=0;was_enabled=False
    while True:
        try:
            client=Client(cfg['endpoint'],timeout=2)
            if cfg.get('security_string'):client.set_security_string(cfg['security_string'])
            if cfg.get('username_env') and os.environ.get(cfg['username_env']):client.set_user(os.environ[cfg['username_env']])
            if cfg.get('password_env') and os.environ.get(cfg['password_env']):client.set_password(os.environ[cfg['password_env']])
            with client:
                nodes=[client.get_node(cfg['nodes'][n]) for n in ['input','output','enable']]
                while True:
                    dvs=[n.read_data_value() for n in nodes]
                    for d in dvs:d.StatusCode.check()
                    p=np.asarray(dvs[0].Value.Value,np.float32);o=np.asarray(dvs[1].Value.Value,np.float32);enabled=bool(dvs[2].Value.Value)
                    if enabled and not was_enabled:history.clear();lastseq=-1;lasttime=-1
                    was_enabled=enabled
                    valid=(len(p)==48 and len(o)==20 and o[0]==o[-1] and o[0]>=1 and p[0]==p[-1] and p[0]==o[0] and o[16]==5 and np.array_equal(checksum(o[:17]),o[17:19]) and np.array_equal(checksum(p[:45]),p[45:47]))
                    if valid and o[0]!=lastseq:
                        if float(o[11])<lasttime:history.clear()
                        tw=min(float(p[15]),max(float(p[9]),float(o[14])-float(o[1])/float(p[44])))
                        row=dict(seq=int(o[0]),t=float(o[11]),T=float(o[14]),c=float(o[13]),q=float(o[15])/1000,
                                 u=float(o[1])/1000,r=float(p[5]),e=float(o[2]),s=float(o[3]),alarm=int(o[5]),
                                 tw=tw,K=float(o[8]),modo=int(o[10]),edad=float(o[12]))
                        history.append(row);lastseq=float(o[0]);lasttime=float(o[11]);lastchange=time.monotonic()
                    live=enabled and valid and o[5]==0 and float(o[12])<=float(p[39]) and time.monotonic()-lastchange<1
                    with lock:state=dict(target=cfg['target'],connected=bool(live),message='Muestras OPC UA vigentes' if live else 'Sin ensayo activo o datos caducos',history=list(history),last=history[-1] if history else None)
                    time.sleep(.2)
        except Exception as e:
            with lock:state.update(connected=False,message=f'{type(e).__name__}: sin conexion OPC UA')
            time.sleep(1)

class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path=='/api/status':
            with lock:data=json.dumps(state,allow_nan=False).encode()
            content='application/json'
        elif self.path in ('/','/index.html'):
            data=(Path(__file__).resolve().parent/'monitor.html').read_bytes();content='text/html; charset=utf-8'
        else:self.send_error(404);return
        self.send_response(200);self.send_header('Content-Type',content);self.send_header('Cache-Control','no-store');self.end_headers();self.wfile.write(data)
    def log_message(self,*args):pass

if __name__=='__main__':
    logging.basicConfig(level=logging.ERROR)
    ap=argparse.ArgumentParser();ap.add_argument('--config',required=True);ap.add_argument('--port',type=int,default=48552);a=ap.parse_args()
    cfg=json.loads(Path(a.config).read_text());assert cfg['configured']
    # Se usa el mismo endpoint/NodeIds, sin ninguna operacion write.
    threading.Thread(target=acquire,args=(cfg,),daemon=True).start()
    print(json.dumps(dict(monitor='ready',url=f'http://127.0.0.1:{a.port}',read_only=True,target=cfg['target'])),flush=True)
    ThreadingHTTPServer(('127.0.0.1',a.port),Handler).serve_forever()
