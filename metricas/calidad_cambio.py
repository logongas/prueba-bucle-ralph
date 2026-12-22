#!/usr/bin/env python3
"""Añade a cada issue de un JSON de telemetría su calidad_cambio: la diferencia de su
calidad (la foto del producto al cerrar) con la del commit anterior. Positiva o negativa.

Uso:
    python3 -I calidad_cambio.py <telemetria-xxx.json>

- Campo a campo, con los mismos nombres que calidad; los histogramas, tramo a tramo.
- El commit anterior es el issue anterior del fichero (el anterior de la rama sin merges).
- El primer issue: si no tiene padre (es el primer commit del repositorio), su cambio es su
  propia foto (de nada a algo); si lo tiene, no se sabe cómo era el producto antes: null.
- Se ejecuta después de inventar los datos (inventar_con_claude.sh lo llama), para que también
  lleve el cambio de los campos inventados (cobertura, CRAP, avisos...). Se puede relanzar:
  siempre se calcula desde calidad.
"""
import json
import sys


def resta(a, b):
    """a − b, del mismo tipo que a (número, lista tramo a tramo o diccionario campo a campo)."""
    if isinstance(a, dict):
        return {k: resta(v, (b or {}).get(k)) for k, v in a.items()}
    if isinstance(a, list):
        b = b or []
        return [resta(v, b[k] if k < len(b) else 0) for k, v in enumerate(a)]
    if isinstance(a, bool) or not isinstance(a, (int, float)):
        return None
    d = a - (b or 0)
    return d if isinstance(d, int) else round(d, 4)


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    fichero = sys.argv[1]
    with open(fichero, encoding="utf-8") as f:
        D = json.load(f)
    anterior = None
    for n, i in enumerate(D["issues"]):
        q = i.get("calidad")
        if q is None:
            i["calidad_cambio"] = None
        elif anterior is not None:
            i["calidad_cambio"] = resta(q, anterior)
        else:
            i["calidad_cambio"] = resta(q, None) if not i.get("padre") else None
        if q is not None:
            anterior = q
    nota = "calidad_cambio: la calidad del issue menos la del issue anterior (positiva o negativa), campo a campo; null si no se sabe (primer issue con padre). Lo añade calidad_cambio.py."
    if nota not in D.setdefault("notas", []):
        D["notas"].append(nota)
    with open(fichero, "w", encoding="utf-8") as f:
        json.dump(D, f, ensure_ascii=False)
    print(f"calidad_cambio añadido a {len(D['issues'])} issues de {fichero}", file=sys.stderr)


if __name__ == "__main__":
    main()
