#!/bin/bash
# =============================================================================
# entrypoint.sh
# Punto de entrada del contenedor: arranca todos los servicios de Hadoop
# en modo pseudo-distribuido (single node) y luego ejecuta el pipeline.
#
# Modo pseudo-distribuido = todos los daemons en un solo contenedor,
# pero comunicándose via HDFS y YARN como si fuera un clúster real.
# =============================================================================

set -e  # Salir si cualquier comando falla

# Hardcodeamos HADOOP_HOME porque al sobrescribir el ENTRYPOINT de la imagen
# padre, las variables definidas via scripts de shell (no via ENV de Docker)
# pueden no estar disponibles.
export HADOOP_HOME=${HADOOP_HOME:-/opt/hadoop}
export PATH=$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$PATH

echo ""
echo "╔══════════════════════════════════════════════════════════╗"
echo "║   SISTEMA DE CONTEO DE VOTOS - HADOOP PSEUDO-DISTRIBUTED ║"
echo "╚══════════════════════════════════════════════════════════╝"
echo ""

# ----- Variables de entorno necesarias para root -----
export HDFS_NAMENODE_USER=root
export HDFS_DATANODE_USER=root
export HDFS_SECONDARYNAMENODE_USER=root
export YARN_RESOURCEMANAGER_USER=root
export YARN_NODEMANAGER_USER=root

# Detectar JAVA_HOME si no está definido
if [ -z "$JAVA_HOME" ]; then
    JAVA_BIN=$(readlink -f "$(which java)" 2>/dev/null || echo "")
    if [ -n "$JAVA_BIN" ]; then
        export JAVA_HOME=$(dirname $(dirname "$JAVA_BIN"))
        echo "INFO: JAVA_HOME detectado: $JAVA_HOME"
    else
        echo "ERROR: No se encontró Java. Saliendo."
        exit 1
    fi
fi
echo "INFO: JAVA_HOME    = $JAVA_HOME"
echo "INFO: HADOOP_HOME  = $HADOOP_HOME"
echo "INFO: PATH         = $PATH"
echo ""

# ----- Paso 1: Formatear el NameNode (solo si no fue formateado antes) -----
echo "[1/5] Preparando HDFS NameNode..."
if [ ! -d /hadoop/dfs/name/current ]; then
    echo "      Formateando NameNode por primera vez..."
    mkdir -p /hadoop/dfs/name /hadoop/dfs/data
    $HADOOP_HOME/bin/hdfs namenode -format -force -nonInteractive 2>&1 | \
        grep -E "(INFO|WARN|ERROR|Storage)" | head -20
    echo "      ✓ NameNode formateado."
else
    echo "      ✓ NameNode ya formateado, saltando."
fi
echo ""

# ----- Paso 2: Iniciar los daemons de HDFS -----
echo "[2/5] Iniciando daemons HDFS..."
$HADOOP_HOME/bin/hdfs --daemon start namenode
echo "      ✓ NameNode iniciado."
sleep 3

$HADOOP_HOME/bin/hdfs --daemon start datanode
echo "      ✓ DataNode iniciado."
sleep 3

# Esperar a que HDFS esté listo
echo "      Esperando que HDFS esté listo..."
for i in $(seq 1 20); do
    if $HADOOP_HOME/bin/hdfs dfs -ls / >/dev/null 2>&1; then
        echo "      ✓ HDFS listo."
        break
    fi
    if [ $i -eq 20 ]; then
        echo "      ERROR: HDFS no respondió a tiempo."
        exit 1
    fi
    sleep 3
done
echo ""

# ----- Paso 3: Iniciar los daemons de YARN -----
echo "[3/5] Iniciando daemons YARN..."
$HADOOP_HOME/bin/yarn --daemon start resourcemanager
echo "      ✓ ResourceManager iniciado."
sleep 5

$HADOOP_HOME/bin/yarn --daemon start nodemanager
echo "      ✓ NodeManager iniciado."
sleep 5

# Esperar a que YARN esté listo
echo "      Esperando que YARN esté listo..."
for i in $(seq 1 20); do
    if $HADOOP_HOME/bin/yarn node -list 2>/dev/null | grep -q "Total Nodes"; then
        echo "      ✓ YARN listo."
        break
    fi
    if [ $i -eq 20 ]; then
        echo "      ADVERTENCIA: YARN tardó en responder, continuando de todas formas..."
        break
    fi
    sleep 3
done
echo ""

# ----- Paso 4: Ejecutar el pipeline MapReduce -----
echo "[4/5] Ejecutando el pipeline MapReduce de votos..."
echo ""
/bin/bash /run_mapreduce.sh
echo ""

echo "[5/5] ¡Pipeline completado!"
echo ""
echo "╔══════════════════════════════════════════════════════════╗"
echo "║   Resultados disponibles en la carpeta results/          ║"
echo "║                                                           ║"
echo "║   Interfaces web del clúster (mientras corre):           ║"
echo "║   NameNode UI: http://localhost:9870                      ║"
echo "║   YARN UI:     http://localhost:8088                      ║"
echo "╚══════════════════════════════════════════════════════════╝"
echo ""

# Mantener el contenedor corriendo para poder explorar las UIs web
echo "Contenedor corriendo. Presiona Ctrl+C para detenerlo."
echo "(Puedes explorar HDFS en http://localhost:9870 y YARN en http://localhost:8088)"

# Mantener vivo el contenedor
tail -f /dev/null
