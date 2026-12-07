"""Ejecuta solo los tres servicios de prueba en la interfaz loopback."""
import os
import json
from pathlib import Path
import socket
import subprocess
import sys
import time
from urllib.request import urlopen


def wait_port(port, process):
    deadline = time.monotonic() + 30
    while time.monotonic() < deadline and process.poll() is None:
        try:
            with socket.create_connection(("127.0.0.1", port), timeout=.1):
                return
        except OSError:
            time.sleep(.1)
    raise RuntimeError(f"El servicio del puerto {port} no inició. Consulta los logs.")


def main():
    here = Path(__file__).resolve().parent
    results = here.parent / "resultados"
    results.mkdir(exist_ok=True)
    services = [
        ("servidor_prueba.py", 48551, []),
        ("bridge_opcua.py", 48550, ["--config", str(here / "config_local.json")]),
        ("monitor_opcua.py", 48552, ["--config", str(here / "config_local.json")]),
    ]
    env = os.environ.copy()
    vendor = here / "vendor"
    if vendor.is_dir():
        env["PYTHONPATH"] = str(vendor) + os.pathsep + env.get("PYTHONPATH", "")
    children = []
    try:
        for filename, port, args in services:
            with socket.socket() as probe:
                if probe.connect_ex(("127.0.0.1", port)) == 0:
                    raise RuntimeError(f"El puerto local {port} ya está ocupado.")
            with (results / (Path(filename).stem + ".log")).open("w", encoding="utf-8") as log:
                process = subprocess.Popen([sys.executable, "-u", str(here / filename), *args],
                                           stdout=log, stderr=subprocess.STDOUT, env=env)
            children.append(process)
            wait_port(port, process)
        print("RXA v5 listo. MATLAB: PRUEBA_B. Monitor: http://127.0.0.1:48552", flush=True)
        if len(sys.argv)>2 and sys.argv[1]=="--exec":
            command=subprocess.run(sys.argv[2:],env=env)
            time.sleep(.45)
            with urlopen("http://127.0.0.1:48552/api/status",timeout=2) as response:
                status=json.load(response)
            (results/"monitor_B.json").write_text(json.dumps(status,indent=2),encoding="utf-8")
            return command.returncode
        while all(p.poll() is None for p in children):
            time.sleep(.4)
        raise RuntimeError("Un servicio terminó. Consulta resultados/*.log.")
    except KeyboardInterrupt:
        pass
    finally:
        for process in children:
            if process.poll() is None:
                process.terminate()
        for process in children:
            process.wait(timeout=5)


if __name__ == "__main__":
    raise SystemExit(main())
