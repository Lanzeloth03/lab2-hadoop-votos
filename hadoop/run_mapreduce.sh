#!/bin/bash
# =============================================================================
# run_mapreduce.sh
# Script principal que orquesta todo el pipeline de Hadoop MapReduce
# para el conteo de votos electorales.
#
# Pasos que ejecuta:
#   1. Crea el directorio de entrada en HDFS
#   2. Copia los archivos CSV de votos a HDFS
#   3. Ejecuta el job MapReduce con Hadoop Streaming
#   4. Descarga la salida del reducer desde HDFS
#   5. Genera los archivos CSV de resultados finales
# =============================================================================

set -e  # Salir si cualquier comando falla

echo "============================================================"
echo "  SISTEMA DE CONTEO DE VOTOS - HADOOP MAPREDUCE"
echo "============================================================"

# ----- Configuración -----
HDFS_INPUT_DIR="/user/hadoop/votes/input"
HDFS_OUTPUT_DIR="/user/hadoop/votes/output"
LOCAL_DATA_DIR="/data"
LOCAL_OUTPUT_DIR="/output"
RESULTS_DIR="/results"

# Crear directorio de salida local
mkdir -p "$LOCAL_OUTPUT_DIR"
mkdir -p "$RESULTS_DIR"

# ----- Paso 1: Limpiar directorios anteriores en HDFS -----
echo ""
echo "[1/5] Preparando HDFS..."
hdfs dfs -rm -r -f "$HDFS_INPUT_DIR"  2>/dev/null || true
hdfs dfs -rm -r -f "$HDFS_OUTPUT_DIR" 2>/dev/null || true

# Crear el directorio de entrada en HDFS
hdfs dfs -mkdir -p "$HDFS_INPUT_DIR"
echo "    ✓ Directorio HDFS creado: $HDFS_INPUT_DIR"

# ----- Paso 2: Cargar archivos CSV de votos en HDFS -----
echo ""
echo "[2/5] Cargando archivos de votos en HDFS..."
for csv_file in "$LOCAL_DATA_DIR"/*.csv; do
    filename=$(basename "$csv_file")
    hdfs dfs -put "$csv_file" "$HDFS_INPUT_DIR/$filename"
    echo "    ✓ Cargado: $filename"
done

echo ""
echo "    Archivos en HDFS ($HDFS_INPUT_DIR):"
hdfs dfs -ls "$HDFS_INPUT_DIR"

# ----- Paso 3: Ejecutar el job MapReduce con Hadoop Streaming -----
echo ""
echo "[3/5] Ejecutando job MapReduce (Hadoop Streaming)..."
echo "    Mapper:  /mapreduce/mapper.py"
echo "    Reducer: /mapreduce/reducer.py"
echo ""

# El comando hadoop jar no expande globs de shell.
# Usamos find para obtener la ruta exacta del JAR de Streaming.
STREAMING_JAR=$(find ${HADOOP_HOME}/share/hadoop/tools/lib -name "hadoop-streaming-*.jar" 2>/dev/null | head -1)

if [ -z "$STREAMING_JAR" ]; then
    echo "ERROR: No se encontró hadoop-streaming JAR en $HADOOP_HOME/share/hadoop/tools/lib/"
    echo "       Archivos disponibles:"
    ls ${HADOOP_HOME}/share/hadoop/tools/lib/ 2>/dev/null || echo "       (directorio no encontrado)"
    exit 1
fi
echo "    JAR: $STREAMING_JAR"
echo ""

hadoop jar "$STREAMING_JAR" \
  -files /mapreduce/mapper.py,/mapreduce/reducer.py \
  -mapper  "python3 mapper.py" \
  -reducer "python3 reducer.py" \
  -input   "$HDFS_INPUT_DIR" \
  -output  "$HDFS_OUTPUT_DIR"

echo ""
echo "    ✓ Job MapReduce completado."

# ----- Paso 4: Descargar resultados desde HDFS -----
echo ""
echo "[4/5] Descargando resultados desde HDFS..."
hdfs dfs -get "$HDFS_OUTPUT_DIR/part-00000" "$LOCAL_OUTPUT_DIR/reducer_output.txt" 2>/dev/null || \
hdfs dfs -getmerge "$HDFS_OUTPUT_DIR" "$LOCAL_OUTPUT_DIR/reducer_output.txt"

echo "    ✓ Salida del reducer guardada en: $LOCAL_OUTPUT_DIR/reducer_output.txt"
echo ""
echo "    Vista previa de la salida del reducer:"
echo "    ----------------------------------------"
cat "$LOCAL_OUTPUT_DIR/reducer_output.txt"
echo "    ----------------------------------------"

# ----- Paso 5: Generar archivos de resultados finales -----
echo ""
echo "[5/5] Generando archivos de resultados finales..."
python3 /mapreduce/generate_results.py "$LOCAL_OUTPUT_DIR/reducer_output.txt"

echo ""
echo "============================================================"
echo "  ¡Pipeline completado! Archivos generados:"
echo "    $RESULTS_DIR/total_votes.csv"
echo "    $RESULTS_DIR/votes_by_city.csv"
echo "    $RESULTS_DIR/votes_by_region.csv"
echo "============================================================"
