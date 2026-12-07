"""Exporta columnas del ensayo A al esquema que lee la animación."""
from csv import DictReader, DictWriter
from pathlib import Path


def main():
    programs=Path(__file__).resolve().parents[1]
    source=programs/"resultados/senales_18h.csv"
    target=programs.parent/"Animación reactor etileno-polietileno/Proyecto/Assets/Resources/Datos/curvas_simulink.csv"
    mapping={"Tiempo_s":"Tiempo_s","Consigna_K":"Consigna_K","Actividad":"Actividad",
             "Cf_mol_m3":"Cf_mol_m3","Factor_caudal_gas":"FactorFg","Cambio_Tw_K":"CambioTw_K",
             "K_AISMC":"AISMC_K_K_s2"}
    for name in ("PID","SMC","AISMC"):
        for variable,unit in (("T","K"),("Tw","K"),("c","mol_m3"),("q","W")):
            mapping[f"{variable}_{name}_{unit}"]=f"{name}_{variable}_{unit}"
    with source.open(encoding="utf-8-sig",newline="") as f:
        records=list(DictReader(f))
    assert len(records)==12961 and float(records[-1]["Tiempo_s"])==64800
    with target.open("w",encoding="utf-8",newline="") as f:
        writer=DictWriter(f,mapping.keys())
        writer.writeheader()
        writer.writerows({key:row[column] for key,column in mapping.items()} for row in records)
    print(target)


if __name__=="__main__":
    main()
