#!/usr/bin/env python3
"""
MAPPER - Conteo de Votos por Elecciones
========================================
Lee líneas de un CSV de votos desde stdin y emite pares clave-valor.

Formato de entrada CSV:
  vote_id,city,region,candidate,party,event_time

Salida del mapper (stdout):
  candidate\t1
  city|candidate\t1
  region|candidate\t1

Estas tres claves permiten al reducer contar:
  1. Votos totales por candidato
  2. Votos por ciudad y candidato
  3. Votos por región y candidato
"""

import sys

def main():
    """Función principal del mapper."""
    for line in sys.stdin:
        # Limpiamos espacios y saltos de línea
        line = line.strip()
        
        # Saltamos la cabecera del CSV y líneas vacías
        if not line or line.startswith("vote_id"):
            continue
        
        try:
            # Parseamos el CSV: vote_id,city,region,candidate,party,event_time
            fields = line.split(",")
            
            if len(fields) < 6:
                # Línea incompleta, la ignoramos
                continue
            
            vote_id   = fields[0].strip()
            city      = fields[1].strip()
            region    = fields[2].strip()
            candidate = fields[3].strip()
            party     = fields[4].strip()
            # event_time = fields[5].strip()  # No lo necesitamos para el conteo
            
            # Validación básica
            if not candidate or not city or not region:
                continue
            
            # Emitimos tres tipos de pares clave-valor:
            
            # 1. Voto total por candidato
            #    Clave: "TOTAL|<candidato>"
            print(f"TOTAL|{candidate}\t1")
            
            # 2. Voto por ciudad y candidato
            #    Clave: "CITY|<ciudad>|<candidato>"
            print(f"CITY|{city}|{candidate}\t1")
            
            # 3. Voto por región y candidato
            #    Clave: "REGION|{region}|{candidate}"
            print(f"REGION|{region}|{candidate}\t1")
            
        except Exception as e:
            # Si hay error en una línea, la ignoramos y continuamos
            sys.stderr.write(f"ERROR en mapper, línea: {line!r} -> {e}\n")
            continue

if __name__ == "__main__":
    main()
