"""Comprobaciones de la propuesta ST en el intérprete, no en Studio 5000."""
import json
from pathlib import Path
import numpy as np
from st_runtime import Runtime, checksum


def frame(mode, sequence=1, t=0, temperature=360):
    packet=np.asarray([
        sequence,t,50,temperature,19000,360,0,0,mode,280,.001,100,.001,9000/1.987,
        360,380,.5,.0002,330,1e6,360,.01,4e-5 if mode==4 else 1e-5,.001,
        2.5e-5,.00025245,.25,.001,3e-7,.001,0,65000,.2,30000,10,290,400,500,
        100000,.8,0,2e-4,5,32705,1376.0025544,0,0,sequence],dtype=np.float32)
    packet[45:47]=checksum(packet[:45])
    return packet


def exchange(rt, packet):
    rt.env["RX_In"][:]=packet
    rt.run()
    reply=rt.env["RX_Out"].copy()
    assert np.array_equal(checksum(reply[:17]),reply[17:19])
    return reply


def main():
    results={}
    for mode in (4,5):
        rt=Runtime()
        rt.reset()
        nominal=exchange(rt,frame(mode))
        assert nominal[0]==1 and nominal[5]==0 and abs(nominal[1]-19000)<.05
        warm=exchange(rt,frame(mode,2,.2,360.2))
        assert warm[0]==2 and warm[5]==0 and warm[1]>nominal[1]
        bad=frame(mode,3,.4); bad[3]+=1
        assert exchange(rt,bad)[0]==2
        assert exchange(rt,frame(mode,4,.6))[0]==2
        for _ in range(82):
            rt.run()
        assert rt.env["Alarm"]==4 and rt.env["FaultLatched"] and rt.env["PrevU"]==65000
        rt.run()
        assert rt.env["Alarm"]==4
        rt.reset()
        assert exchange(rt,frame(mode))[5]==0
        invalid=exchange(rt,frame(mode,2,.2,420))
        assert invalid[5]==5 and rt.env["FaultLatched"]
        results[str(mode)]={"nominal_W":float(nominal[1]),"above_reference_W":float(warm[1]),
                            "rejects_corruption":True,"rejects_skipped_sequence":True,
                            "latches_watchdog":True,"resets":True,"latches_invalid_temperature":True}
    folder=Path(__file__).resolve().parents[1]/"resultados"
    (folder/"verificacion_ST_v5.json").write_text(json.dumps(results,indent=2),encoding="utf-8")
    print(results)


if __name__=="__main__":
    main()
