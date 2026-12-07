# Control de temperatura del reactor de etileno · EC3

Proyecto del Grupo 2 de Sistemas de Control Avanzado. La planta de tres estados se simula en MATLAB y Simulink y compara las leyes PID, SMC y AISMC. El código de PLC corresponde al montaje propuesto con CompactLogix 1769-L33ER. La prueba de comunicación del repositorio utiliza OPC UA y un intérprete de ST en la PC.

| Carpeta | Contenido |
| --- | --- |
| `Matlab y Simulink/matlab` | Balances, controladores, integración numérica y modelos SLX. |
| `Matlab y Simulink/plc` | Propuesta ST/L5X y mapas de variables para OPC UA y SCADA. |
| `Matlab y Simulink/python` | Puente OPC UA, intérprete, monitor y comprobación del código ST. |
| `Matlab y Simulink/resultados` | Señales y métricas en CSV, figuras MATLAB y registros de pruebas. |
| `Animación reactor etileno-polietileno/Proyecto` | Proyecto de Unity y señales de la planta virtual. |
| [`anexos`](anexos) | Diagramas editables e índice de evidencias. |

## Reproducción

1. En MATLAB R2023b con Simulink, abre `Matlab y Simulink`. Ejecuta `Ejecutar_todo_TIF_grupo_2.m` para recalcular el ensayo de 18 h y la demostración de 10 s con control local. `PRESENTAR_VALIDADO.m` muestra las figuras guardadas. La simulación térmica usa un paso de 5 s.
2. Para el ensayo OPC UA local, instala las dependencias de `python/requirements.txt` con Python 3.12 y ejecuta `python servicios_locales.py` desde esa carpeta. Después ejecuta `PRUEBA_B.m` en MATLAB. El monitor queda en `http://127.0.0.1:48552`. Esta prueba intercambia 21 muestras con un periodo nominal de 0,5 s.
3. Para comprobar el ST en software, ejecuta `python verificar_st_v5.py`. La prueba comprueba el signo de la acción, rechazo de tramas inválidas y supervisión del enlace con el intérprete local. El montaje físico requiere compilar en Studio 5000 y verificar las señales en el controlador.
4. Para ver la animación, abre la carpeta `Proyecto` en Unity 6000.6.7f1 y ejecuta la escena `Assets/Scenes/Reactor_Articulo.unity`. `python exportar_unity.py` actualiza los datos de Unity después de recalcular la planta.

Los archivos `config_local.json` y `config_laboratorio.json` son configuraciones de prueba. El montaje físico usa los NodeId, certificados y credenciales de la instalación. El código lee las credenciales del entorno. Los resultados térmicos del grupo corresponden a esta planta reducida y a sus ajustes.

El modelo y el escenario se inspiran en [Ghasem (2026), *Polymers*, 18, 460](https://doi.org/10.3390/polym18040460). La formulación del controlador y las decisiones de implementación se describen en el informe de la EC3.
