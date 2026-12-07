"""Servidor OPC UA LOCAL con ejecucion del ST entregado.
Es una prueba de software. No es un PLC Logix ni certifica el compilador.
"""
import asyncio,argparse,json,time,logging
from pathlib import Path
import numpy as np
from asyncua import Server,ua
from st_runtime import Runtime

async def main(endpoint):
    print('Inicializando espacio OPC UA local...',flush=True)
    server=Server();await server.init();server.set_endpoint(endpoint)
    server.set_security_policy([ua.SecurityPolicyType.NoSecurity])
    idx=await server.register_namespace('urn:tif:reactor:rxa:v5');assert idx==2
    obj=await server.nodes.objects.add_object(ua.NodeId('RXA_Etileno_Auditado',idx),'RXA_Etileno_Auditado')
    inp=await obj.add_variable(ua.NodeId('RX_In',idx),'RX_In',ua.Variant([0.]*48,ua.VariantType.Float));await inp.set_writable()
    out=await obj.add_variable(ua.NodeId('RX_Out',idx),'RX_Out',ua.Variant([0.]*20,ua.VariantType.Float))
    enable=await obj.add_variable(ua.NodeId('RX_Enable',idx),'RX_Enable',False);await enable.set_writable()
    rt=Runtime();scada={}
    for name,typ in rt.types.items():
        if name.startswith('SCADA_'):
            variant=ua.VariantType.Boolean if typ=='BOOL' else ua.VariantType.Int32 if typ=='DINT' else ua.VariantType.Float
            val=False if typ=='BOOL' else 0 if typ=='DINT' else 0.
            scada[name]=(await obj.add_variable(ua.NodeId(name,idx),name,ua.Variant(val,variant)),variant)
    status=root/'resultados/servidor_prueba_estado.json'
    stats=dict(target='servidor_simulado_ST',endpoint=endpoint,namespace=idx,scans=0,max_scan_execution_s=0,max_schedule_lateness_s=0)
    status.parent.mkdir(exist_ok=True)
    async with server:
        print(json.dumps(dict(server='ready',endpoint=endpoint,target='servidor_simulado_ST')),flush=True)
        deadline=time.perf_counter();lastreply=None;last_report=0
        while True:
            start=time.perf_counter();stats['max_schedule_lateness_s']=max(stats['max_schedule_lateness_s'],max(0,start-deadline))
            rt.env['RX_Enable']=bool(await enable.read_value());rt.env['RX_In'][:]=np.asarray(await inp.read_value(),np.float32)
            rt.run();reply=rt.env['RX_Out'].copy()
            if lastreply is None or not np.array_equal(reply,lastreply):
                await out.write_value(ua.Variant(reply.tolist(),ua.VariantType.Float));lastreply=reply
                for name,(node,variant) in scada.items():
                    v=rt.env[name];v=bool(v) if variant==ua.VariantType.Boolean else int(v) if variant==ua.VariantType.Int32 else float(v)
                    await node.write_value(ua.Variant(v,variant))
            stats['scans']+=1;stats['max_scan_execution_s']=max(stats['max_scan_execution_s'],time.perf_counter()-start)
            if start-last_report>1:
                status.write_text(json.dumps(stats,indent=2),encoding='utf-8');last_report=start
            deadline+=.01
            # Evitar ejecutar varias veces de golpe si el SO se retrasa: se registra.
            now=time.perf_counter()
            if now-deadline>.01:deadline=now
            await asyncio.sleep(max(0,deadline-now))

root=Path(__file__).resolve().parents[1]
if __name__=='__main__':
    logging.basicConfig(level=logging.ERROR)
    ap=argparse.ArgumentParser();ap.add_argument('--endpoint',default='opc.tcp://127.0.0.1:48551/reactor/');args=ap.parse_args()
    asyncio.run(main(args.endpoint))
