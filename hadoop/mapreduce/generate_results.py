#!/usr/bin/env python3
"""
GENERADOR DE RESULTADOS FINALES
=================================
Lee la salida del reducer de Hadoop y genera:
  1. results/total_votes.csv        - Votos totales por candidato con porcentaje y ganador
  2. results/votes_by_city.csv      - Votos por ciudad y candidato
  3. results/votes_by_region.csv    - Votos por región y candidato

Uso:
  python3 generate_results.py <archivo_salida_reducer>
  
Ejemplo:
  python3 generate_results.py /output/reducer_output.txt
"""

import sys
import os
import csv
from collections import defaultdict

def parse_reducer_output(filepath):
    """
    Lee el archivo de salida del reducer y organiza los datos.
    Retorna tres diccionarios: totales, por_ciudad, por_region.
    """
    totales    = defaultdict(int)  # {candidato: votos}
    por_ciudad = defaultdict(lambda: defaultdict(int))   # {ciudad: {candidato: votos}}
    por_region = defaultdict(lambda: defaultdict(int))   # {region: {candidato: votos}}
    
    with open(filepath, "r", encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            
            parts = line.split("\t")
            if len(parts) != 2:
                continue
            
            key   = parts[0].strip()
            count = int(parts[1].strip())
            
            segments = key.split("|")
            
            if segments[0] == "TOTAL" and len(segments) == 2:
                candidate = segments[1]
                totales[candidate] += count
            
            elif segments[0] == "CITY" and len(segments) == 3:
                city      = segments[1]
                candidate = segments[2]
                por_ciudad[city][candidate] += count
            
            elif segments[0] == "REGION" and len(segments) == 3:
                region    = segments[1]
                candidate = segments[2]
                por_region[region][candidate] += count
    
    return totales, por_ciudad, por_region


def generate_total_votes_csv(totales, output_dir):
    """Genera results/total_votes.csv con porcentajes y ganador."""
    total_global = sum(totales.values())
    
    rows = []
    for candidate, votes in totales.items():
        pct = round((votes / total_global) * 100, 1) if total_global > 0 else 0.0
        rows.append({"candidate": candidate, "total_votes": votes, "percentage": pct})
    
    # Ordenamos de mayor a menor
    rows.sort(key=lambda r: r["total_votes"], reverse=True)
    
    # El ganador es el primero
    winner = rows[0]["candidate"] if rows else "N/A"
    
    filepath = os.path.join(output_dir, "total_votes.csv")
    with open(filepath, "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=["candidate", "total_votes", "percentage"])
        writer.writeheader()
        writer.writerows(rows)
    
    print(f"\n>> RESULTADOS TOTALES ({total_global} votos):")
    print(f"{'Candidato':<20} {'Votos':>10} {'Porcentaje':>12}")
    print("-" * 45)
    for row in rows:
        marker = " << GANADOR" if row["candidate"] == winner else ""
        print(f"{row['candidate']:<20} {row['total_votes']:>10} {row['percentage']:>11}%{marker}")
    
    print(f"\nGanador: {winner}")
    print(f"Archivo: {filepath}")
    return winner


def generate_city_csv(por_ciudad, output_dir):
    """Genera results/votes_by_city.csv."""
    rows = []
    for city, candidates in sorted(por_ciudad.items()):
        for candidate, votes in sorted(candidates.items(), key=lambda x: x[1], reverse=True):
            rows.append({"city": city, "candidate": candidate, "votes": votes})
    
    filepath = os.path.join(output_dir, "votes_by_city.csv")
    with open(filepath, "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=["city", "candidate", "votes"])
        writer.writeheader()
        writer.writerows(rows)
    
    print(f"\n>> VOTOS POR CIUDAD:")
    print(f"{'Ciudad':<15} {'Candidato':<20} {'Votos':>8}")
    print("-" * 46)
    for row in rows:
        print(f"{row['city']:<15} {row['candidate']:<20} {row['votes']:>8}")
    print(f"Archivo: {filepath}")


def generate_region_csv(por_region, output_dir):
    """Genera results/votes_by_region.csv."""
    rows = []
    for region, candidates in sorted(por_region.items()):
        for candidate, votes in sorted(candidates.items(), key=lambda x: x[1], reverse=True):
            rows.append({"region": region, "candidate": candidate, "votes": votes})
    
    filepath = os.path.join(output_dir, "votes_by_region.csv")
    with open(filepath, "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=["region", "candidate", "votes"])
        writer.writeheader()
        writer.writerows(rows)
    
    print(f"\n>> VOTOS POR REGION:")
    print(f"{'Region':<15} {'Candidato':<20} {'Votos':>8}")
    print("-" * 46)
    for row in rows:
        print(f"{row['region']:<15} {row['candidate']:<20} {row['votes']:>8}")
    print(f"Archivo: {filepath}")


def main():
    if len(sys.argv) < 2:
        print("Uso: python3 generate_results.py <archivo_salida_reducer>")
        sys.exit(1)
    
    input_file = sys.argv[1]
    output_dir = "/results"
    os.makedirs(output_dir, exist_ok=True)
    
    if not os.path.exists(input_file):
        print(f"ERROR: No se encontró el archivo: {input_file}")
        sys.exit(1)
    
    print("=" * 55)
    print("   SISTEMA DE CONTEO DE VOTOS - RESULTADO FINAL")
    print("=" * 55)
    
    totales, por_ciudad, por_region = parse_reducer_output(input_file)
    
    winner = generate_total_votes_csv(totales, output_dir)
    generate_city_csv(por_ciudad, output_dir)
    generate_region_csv(por_region, output_dir)
    
    print("\n" + "=" * 55)
    print(f"RESULTADOS GENERADOS EN: {output_dir}/")
    print("=" * 55)

if __name__ == "__main__":
    main()
