#!/bin/bash
# =============================================================================
# hadoop-env.sh
# Variables de entorno para los daemons de Hadoop.
# Este archivo es leído por todos los scripts de inicio de Hadoop.
# =============================================================================

# Detectar JAVA_HOME automáticamente si no está definido
if [ -z "$JAVA_HOME" ]; then
    # Detecta el Java instalado siguiendo el symlink
    JAVA_BIN=$(readlink -f "$(which java)" 2>/dev/null)
    if [ -n "$JAVA_BIN" ]; then
        export JAVA_HOME=$(dirname $(dirname "$JAVA_BIN"))
    fi
fi

# Necesario para correr los daemons de HDFS y YARN como root
# (solo para entornos de laboratorio/educación)
export HDFS_NAMENODE_USER=root
export HDFS_DATANODE_USER=root
export HDFS_SECONDARYNAMENODE_USER=root
export YARN_RESOURCEMANAGER_USER=root
export YARN_NODEMANAGER_USER=root

# Opciones JVM para el NameNode (reducidas para labs con poca RAM)
export HDFS_NAMENODE_OPTS="-Xmx512m"
export HDFS_DATANODE_OPTS="-Xmx512m"
export YARN_RESOURCEMANAGER_OPTS="-Xmx512m"
export YARN_NODEMANAGER_OPTS="-Xmx512m"
