#!/usr/bin/env python3
"""
REDUCER - Conteo de Votos por Elecciones
==========================================
Recibe los pares clave-valor del mapper (ya ordenados por Hadoop)
y los agrega para producir los conteos finales.

Formato de entrada (stdin, ordenado por clave):
  CITY|Arequipa|Carlos Ruiz\t1
  CITY|Arequipa|Carlos Ruiz\t1
  CITY|Lima|Ana Torres\t1
  REGION|Arequipa|Carlos Ruiz\t1
  TOTAL|Ana Torres\t1
  TOTAL|Carlos Ruiz\t1
  ...

Formato de salida (stdout):
  TOTAL|Ana Torres\t<conteo>
  CITY|Lima|Ana Torres\t<conteo>
  REGION|Lima|Ana Torres\t<conteo>
"""

import sys

def main():
    """Función principal del reducer."""
    current_key = None
    current_count = 0
    
    for line in sys.stdin:
        line = line.strip()
        
        if not line:
            continue
        
        try:
            # Separamos la clave del valor usando tab
            parts = line.split("\t")
            if len(parts) != 2:
                continue
            
            key   = parts[0].strip()
            value = parts[1].strip()
            
            count = int(value)
            
            # Si la clave es la misma que la anterior, acumulamos
            if key == current_key:
                current_count += count
            else:
                # Si tenemos una clave anterior, la emitimos
                if current_key is not None:
                    print(f"{current_key}\t{current_count}")
                
                # Comenzamos a contar la nueva clave
                current_key   = key
                current_count = count
        
        except Exception as e:
            sys.stderr.write(f"ERROR en reducer, línea: {line!r} -> {e}\n")
            continue
    
    # Emitimos la última clave acumulada
    if current_key is not None:
        print(f"{current_key}\t{current_count}")

if __name__ == "__main__":
    main()
