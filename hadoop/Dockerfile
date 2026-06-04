FROM apache/hadoop:3.3.6

# =============================================================================
# Dockerfile - Hadoop Vote Counter (modo pseudo-distribuido, single container)
#
# Este Dockerfile toma la imagen oficial de Hadoop y:
#   1. Instala Python 3 (corrigiendo el problema de CentOS 7 EOL)
#   2. Copia los archivos de configuración XML de Hadoop directamente
#      (bypassa el problemático envtoconf.py)
#   3. Copia los datos de votos y los scripts MapReduce
#   4. Define su propio ENTRYPOINT que arranca los daemons y ejecuta el job
# =============================================================================

# Necesitamos root para instalar paquetes y copiar configs del sistema
USER root

# ── Fix CentOS 7 EOL ──────────────────────────────────────────────────────────
# CentOS 7 llegó a su fin de vida en junio 2024.
# Sus mirrors públicos ya no sirven paquetes.
# Esta línea redirige yum al archivo histórico (vault) donde siguen disponibles.
RUN sed -i 's/mirrorlist/#mirrorlist/g' /etc/yum.repos.d/CentOS-*.repo && \
    sed -i 's|#baseurl=http://mirror.centos.org|baseurl=http://vault.centos.org|g' \
        /etc/yum.repos.d/CentOS-*.repo && \
    yum install -y python3 && \
    yum clean all

# ── Configuración de Hadoop ────────────────────────────────────────────────────
# Copiamos los archivos XML de configuración directamente al directorio de
# Hadoop, sin pasar por envtoconf.py (que convierte variables de entorno a XML).
# Esto es más confiable y transparente para los estudiantes.
COPY config/core-site.xml    /opt/hadoop/etc/hadoop/core-site.xml
COPY config/hdfs-site.xml    /opt/hadoop/etc/hadoop/hdfs-site.xml
COPY config/yarn-site.xml    /opt/hadoop/etc/hadoop/yarn-site.xml
COPY config/mapred-site.xml  /opt/hadoop/etc/hadoop/mapred-site.xml
COPY config/hadoop-env.sh    /opt/hadoop/etc/hadoop/hadoop-env.sh
RUN chmod 644 /opt/hadoop/etc/hadoop/core-site.xml \
              /opt/hadoop/etc/hadoop/hdfs-site.xml \
              /opt/hadoop/etc/hadoop/yarn-site.xml \
              /opt/hadoop/etc/hadoop/mapred-site.xml && \
    chmod 755 /opt/hadoop/etc/hadoop/hadoop-env.sh

# ── Datos y Scripts ───────────────────────────────────────────────────────────
# Crear directorios necesarios
RUN mkdir -p /data /mapreduce /output /results /hadoop/dfs/name /hadoop/dfs/data

# Archivos CSV de votos (3 ciudades)
COPY data/ /data/

# Scripts Python de MapReduce
COPY mapreduce/mapper.py           /mapreduce/mapper.py
COPY mapreduce/reducer.py          /mapreduce/reducer.py
COPY mapreduce/generate_results.py /mapreduce/generate_results.py
RUN chmod +x /mapreduce/mapper.py \
             /mapreduce/reducer.py \
             /mapreduce/generate_results.py

# Script orquestador del pipeline
COPY run_mapreduce.sh /run_mapreduce.sh
RUN chmod +x /run_mapreduce.sh

# Script de inicio del contenedor
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# ── Variables de entorno ───────────────────────────────────────────────────────
# Definimos HADOOP_HOME explícitamente (la imagen padre lo define via scripts
# de shell, no via ENV de Docker, por lo que puede no estar disponible al
# sobrescribir el ENTRYPOINT).
ENV HADOOP_HOME=/opt/hadoop
ENV PATH=/opt/hadoop/bin:/opt/hadoop/sbin:${PATH}

# Necesario para que los daemons HDFS y YARN corran como root en el lab
ENV HDFS_NAMENODE_USER=root
ENV HDFS_DATANODE_USER=root
ENV HDFS_SECONDARYNAMENODE_USER=root
ENV YARN_RESOURCEMANAGER_USER=root
ENV YARN_NODEMANAGER_USER=root

# ── Entrypoint ─────────────────────────────────────────────────────────────────
# Sobrescribimos el ENTRYPOINT de la imagen padre (que usaba envtoconf.py)
# con nuestro propio script que arranca los daemons y ejecuta el pipeline.
ENTRYPOINT ["/bin/bash", "/entrypoint.sh"]
