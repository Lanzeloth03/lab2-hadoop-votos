# 🗳️ Sistema de Conteo de Votos — Hadoop MapReduce

> **Grupo 1 · Curso: Ingeniería de Datos · Lab 2**
> Tecnología: Apache Hadoop 3.3.6 · HDFS · MapReduce · Docker

---

## 📋 Descripción

Sistema distribuido de conteo de votos electorales que simula el día de
elecciones en el **Perú**. Las 25 regiones del país envían archivos CSV
con registros de votación. El sistema los almacena en **HDFS** y los
procesa con un **job MapReduce** para calcular:

- ✅ Votos totales por candidato (con ganador)
- ✅ Votos por ciudad
- ✅ Votos por región

---

## 🏗️ Arquitectura del Sistema

```
┌─────────────────────────────────────────────────────────────────────┐
│                 CONTENEDOR DOCKER (modo pseudo-distribuido)          │
│                                                                      │
│   25 archivos CSV (ciudades)                                         │
│         │                                                            │
│         │  hdfs dfs -put                                             │
│         ▼                                                            │
│   ┌─────────────────────────────────────────────────────────────┐   │
│   │              HDFS — Hadoop Distributed File System          │   │
│   │  ┌──────────────┐       ┌────────────────────────────────┐  │   │
│   │  │  NameNode    │──────▶│          DataNode              │  │   │
│   │  │  (metadata)  │       │  lima_votes.csv    [bloque 1]  │  │   │
│   │  │  :9870 (UI)  │       │  arequipa_votes.csv [bloque 2] │  │   │
│   │  └──────────────┘       │  cusco_votes.csv   [bloque 3]  │  │   │
│   │                         │  ... (25 ciudades)             │  │   │
│   │                         └────────────────────────────────┘  │   │
│   └─────────────────────────────────────────────────────────────┘   │
│         │                                                            │
│         │  Hadoop Streaming (MapReduce job)                          │
│         ▼                                                            │
│   ┌─────────────────────────────────────────────────────────────┐   │
│   │              YARN — Orquestador de Recursos                 │   │
│   │  ┌──────────────────┐    ┌──────────────────────────────┐  │   │
│   │  │ ResourceManager  │───▶│        NodeManager           │  │   │
│   │  │   :8088 (UI)     │    │  Mapper × 25  →  Reducer × 1 │  │   │
│   │  └──────────────────┘    └──────────────────────────────┘  │   │
│   └─────────────────────────────────────────────────────────────┘   │
│         │                                                            │
│         │  hdfs dfs -getmerge + generate_results.py                  │
│         ▼                                                            │
│   results/total_votes.csv                                            │
│   results/votes_by_city.csv                                          │
│   results/votes_by_region.csv   ← montados en Windows               │
└─────────────────────────────────────────────────────────────────────┘
```

### Flujo de datos

```
[Ciudad envía CSV] → [HDFS almacena en bloques] → [Mapper lee y emite pares clave:valor]
      → [Shuffle & Sort agrupa por clave] → [Reducer suma votos] → [CSV de resultados]
```

---

## 📁 Estructura del Proyecto

```
hadoop/
├── 📄 Dockerfile                  ← Imagen personalizada (Hadoop + Python 3)
├── 📄 docker-compose.yml          ← Define el servicio del clúster
├── 📄 entrypoint.sh               ← Arranca daemons HDFS + YARN + pipeline
├── 📄 run_mapreduce.sh            ← Orquesta el job MapReduce paso a paso
│
├── 📂 config/                     ← Configuración XML de Hadoop
│   ├── core-site.xml              ← fs.defaultFS = hdfs://localhost:9000
│   ├── hdfs-site.xml              ← replication=1, rutas de datos
│   ├── yarn-site.xml              ← shuffle, webapp 0.0.0.0:8088
│   ├── mapred-site.xml            ← framework=yarn, classpath jars
│   └── hadoop-env.sh              ← JAVA_HOME, permisos root para lab
│
├── 📂 data/                       ← Archivos de votos (25 ciudades)
│   ├── lima_votes.csv
│   ├── arequipa_votes.csv
│   ├── cusco_votes.csv
│   ├── trujillo_votes.csv
│   ├── chiclayo_votes.csv
│   ├── piura_votes.csv
│   ├── iquitos_votes.csv
│   ├── huancayo_votes.csv
│   ├── tacna_votes.csv
│   ├── puno_votes.csv
│   ├── cajamarca_votes.csv
│   ├── ayacucho_votes.csv
│   ├── huaraz_votes.csv
│   ├── chachapoyas_votes.csv
│   ├── abancay_votes.csv
│   ├── callao_votes.csv
│   ├── huancavelica_votes.csv
│   ├── huanuco_votes.csv
│   ├── ica_votes.csv
│   ├── puerto_maldonado_votes.csv
│   ├── moquegua_votes.csv
│   ├── cerro_de_pasco_votes.csv
│   ├── tarapoto_votes.csv
│   ├── tumbes_votes.csv
│   └── pucallpa_votes.csv
│
├── 📂 mapreduce/                  ← Scripts Python de MapReduce
│   ├── mapper.py                  ← Lee CSV → emite pares clave:valor
│   ├── reducer.py                 ← Suma votos por clave
│   └── generate_results.py       ← Genera CSV finales con ganador
│
└── 📂 results/                    ← Resultados (carpeta montada en Windows)
    ├── total_votes.csv            ← Ganador nacional
    ├── votes_by_city.csv          ← Votos por ciudad
    └── votes_by_region.csv        ← Votos por región
```

---

## 📊 Formato de los Datos de Entrada

Cada ciudad genera un archivo CSV con el siguiente esquema:

```csv
vote_id,city,region,candidate,party,event_time
1,Lima,Lima,Ana Torres,Blue,2026-05-29T08:01:00Z
2,Lima,Lima,Carlos Ruiz,Green,2026-05-29T08:02:00Z
```

| Campo | Descripción |
|-------|-------------|
| `vote_id` | Identificador único del voto |
| `city` | Ciudad donde se emitió el voto |
| `region` | Región/departamento del Perú |
| `candidate` | Candidato votado |
| `party` | Partido político |
| `event_time` | Timestamp ISO 8601 del voto |

---

## ⚙️ Cómo Funciona el MapReduce

### Mapper (`mapper.py`)
Por cada línea del CSV, emite **3 pares clave→valor**:

```
Entrada:  "1,Lima,Lima,Ana Torres,Blue,2026-05-29T08:01:00Z"

Salida:
  TOTAL|Ana Torres        → 1
  CITY|Lima|Ana Torres    → 1
  REGION|Lima|Ana Torres  → 1
```

### Shuffle & Sort *(automático)*
Hadoop agrupa y ordena todas las salidas de los 25 Mappers por clave.

### Reducer (`reducer.py`)
Suma todos los valores de cada clave:

```
TOTAL|Ana Torres  [1,1,1,...] → TOTAL|Ana Torres  189
TOTAL|Carlos Ruiz [1,1,1,...] → TOTAL|Carlos Ruiz  171
```

---

## 🚀 Requisitos

| Herramienta | Versión mínima |
|-------------|---------------|
| Docker Desktop | 4.x |
| RAM disponible para Docker | 4 GB |
| Sistema Operativo | Windows 10/11, macOS, Linux |

---

## ▶️ Cómo Ejecutarlo

### 1. Clonar o descargar el proyecto

```bash
git clone https://github.com/TU-USUARIO/TU-REPO.git
cd TU-REPO/hadoop
```

### 2. Levantar el clúster

```bash
docker-compose up --build
```

> La **primera vez** descarga la imagen de Hadoop (~500 MB). Puede tardar unos minutos.

### 3. Esperar a que el pipeline termine

Cuando veas este mensaje en la terminal, el job ha completado:

```
╔══════════════════════════════════════════════════════════╗
║   Resultados disponibles en la carpeta results/          ║
║   NameNode UI: http://localhost:9870                      ║
║   YARN UI:     http://localhost:8088                      ║
╚══════════════════════════════════════════════════════════╝
Contenedor corriendo. Presiona Ctrl+C para detenerlo.
```

### 4. Ver los resultados

Los archivos CSV se guardan automáticamente en `hadoop/results/`:

```bash
# En Windows: abre la carpeta con el Explorador de archivos
# En terminal:
cat results/total_votes.csv
cat results/votes_by_city.csv
cat results/votes_by_region.csv
```

### 5. Detener el clúster

```bash
# Ctrl+C en la terminal, luego:
docker-compose down
```

---

## 🌐 Interfaces Web

> Las interfaces están disponibles **mientras el contenedor está corriendo**.

| Interfaz | URL | Qué muestra |
|----------|-----|-------------|
| **NameNode UI** | http://localhost:9870 | Estado de HDFS, archivos almacenados, DataNodes |
| **YARN UI** | http://localhost:8088 | Jobs MapReduce, métricas, historial |
| **DataNode UI** | http://localhost:9864 | Bloques almacenados en el DataNode |

### Navegar los archivos en HDFS
```
localhost:9870 → Utilities → Browse the file system
→ /user/hadoop/votes/input/   ← los 25 CSV de ciudades
→ /user/hadoop/votes/output/  ← salida raw del Reducer
```

---

## 📈 Resultados Esperados

### `total_votes.csv`
```
candidate,total_votes,percentage
Ana Torres,189,52.5
Carlos Ruiz,171,47.5
```

### `votes_by_city.csv`
```
city,candidate,votes
Lima,Ana Torres,19
Lima,Carlos Ruiz,11
Arequipa,Carlos Ruiz,16
Arequipa,Ana Torres,9
...
```

### Estadísticas del Job MapReduce
| Métrica | Valor |
|---------|-------|
| Archivos procesados | 25 (uno por ciudad/región) |
| Mappers lanzados | 25 (paralelismo real) |
| Reducers lanzados | 1 |
| Registros de entrada | ~360 líneas CSV |
| Registros de salida | ~75 líneas (pares clave:valor únicos) |

---

## 🗺️ Ciudades Incluidas (25 Regiones del Perú)

| Región | Ciudad capital |
|--------|---------------|
| Lima | Lima |
| Callao | Callao |
| La Libertad | Trujillo |
| Lambayeque | Chiclayo |
| Piura | Piura |
| Loreto | Iquitos |
| Junín | Huancayo |
| Cusco | Cusco |
| Arequipa | Arequipa |
| Puno | Puno |
| Cajamarca | Cajamarca |
| Ayacucho | Ayacucho |
| Áncash | Huaraz |
| Huánuco | Huánuco |
| Ica | Ica |
| San Martín | Tarapoto |
| Tacna | Tacna |
| Ucayali | Pucallpa |
| Amazonas | Chachapoyas |
| Apurímac | Abancay |
| Huancavelica | Huancavelica |
| Madre de Dios | Puerto Maldonado |
| Moquegua | Moquegua |
| Pasco | Cerro de Pasco |
| Tumbes | Tumbes |

---

## 🔄 Comandos Útiles

```bash
# Ver logs del contenedor en tiempo real
docker logs -f lab2-hadoop-vote

# Abrir una terminal dentro del contenedor
docker exec -it lab2-hadoop-vote bash

# Ver archivos en HDFS desde la terminal del contenedor
docker exec lab2-hadoop-vote hdfs dfs -ls /user/hadoop/votes/input/

# Ver el resultado del Reducer directamente
docker exec lab2-hadoop-vote hdfs dfs -cat /user/hadoop/votes/output/part-00000

# Reconstruir la imagen desde cero
docker-compose down
docker-compose up --build
```

---

## ⚖️ Tradeoffs de Hadoop

| ✅ Ventajas | ❌ Desventajas |
|------------|--------------|
| Escala a petabytes de datos | Alta latencia (no apto para tiempo real) |
| Procesamiento paralelo masivo | Overhead grande para datasets pequeños |
| Tolerancia a fallos automática | Configuración compleja |
| Open source y gratuito | Lento comparado con Apache Spark |
| Ecosistema maduro (15+ años) | Requiere administración de clúster |

> **Cuándo usar Hadoop:** cuando los datos no caben en una sola máquina o el procesamiento en una sola máquina tarda demasiado. Para este lab con ~360 votos, Python sería más rápido — Hadoop brilla con millones de registros reales.

---

## 👥 Equipo — Grupo 1

| Nombre | Rol |
|--------|-----|
| _(tu nombre)_ | _(tu rol)_ |
| _(nombre compañero)_ | _(su rol)_ |

---

## 📚 Referencias

- [Apache Hadoop Documentation](https://hadoop.apache.org/docs/r3.3.6/)
- [Hadoop Streaming Guide](https://hadoop.apache.org/docs/r3.3.6/hadoop-streaming/HadoopStreaming.html)
- [HDFS Architecture](https://hadoop.apache.org/docs/current/hadoop-project-dist/hadoop-hdfs/HdfsDesign.html)
- [YARN Architecture](https://hadoop.apache.org/docs/current/hadoop-yarn/hadoop-yarn-site/YARN.html)
