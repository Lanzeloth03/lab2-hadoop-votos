# Grupo 1 — Proyecto Hadoop: Conteo de Votos Electorales

## Descripción

Sistema de conteo de votos electorales usando **Hadoop HDFS** y **MapReduce**.
Diferentes ciudades envían archivos CSV de votos que se cargan en HDFS y se
procesan con un job MapReduce para contar votos por candidato, ciudad y región.

## Diagrama de Arquitectura

```
┌─────────────────────────────────────────────────────────────────┐
│                    HDFS (Sistema de Archivos Distribuido)        │
│                                                                  │
│  ┌─────────────┐     ┌─────────────────────────────────────┐    │
│  │  NameNode   │────▶│           DataNode                  │    │
│  │ (directorio)│     │  lima_votes.csv   (bloque 1, 2...)  │    │
│  │             │     │  arequipa_votes.csv (bloque 1, 2...)│    │
│  └─────────────┘     │  cusco_votes.csv  (bloque 1, 2...)  │    │
│                      └─────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────┘
                               │
                               ▼ (Job MapReduce via YARN)
┌─────────────────────────────────────────────────────────────────┐
│                        YARN (Orquestador)                        │
│                                                                  │
│  ┌──────────────────┐          ┌──────────────────────────┐     │
│  │ ResourceManager  │──────────│      NodeManager         │     │
│  │ (planificador)   │          │ ┌─────────┐ ┌─────────┐  │     │
│  └──────────────────┘          │ │ Mapper  │ │ Reducer │  │     │
│                                │ │  (x3)   │ │  (x1)   │  │     │
│                                │ └─────────┘ └─────────┘  │     │
│                                └──────────────────────────┘     │
└─────────────────────────────────────────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────────┐
│                      Resultados Finales                          │
│                                                                  │
│  results/total_votes.csv     ← ganador + porcentajes            │
│  results/votes_by_city.csv   ← votos por ciudad                 │
│  results/votes_by_region.csv ← votos por región                 │
└─────────────────────────────────────────────────────────────────┘
```

## Flujo de Datos

```
Archivos CSV locales (data/)
        │
        │  docker build + COPY
        ▼
Contenedor vote-mapreduce
        │
        │  hdfs dfs -put
        ▼
HDFS (/user/hadoop/votes/input/)
        │
        │  hadoop streaming
        ▼
MAPPER (mapper.py)
  Lee cada línea CSV → emite:
    "TOTAL|Ana Torres"      → 1
    "CITY|Lima|Ana Torres"  → 1
    "REGION|Lima|Ana Torres"→ 1
        │
        │  shuffle & sort (Hadoop lo hace automático)
        ▼
REDUCER (reducer.py)
  Suma los valores por cada clave
        │
        │  hdfs dfs -getmerge
        ▼
Archivo reducer_output.txt (local)
        │
        │  python3 generate_results.py
        ▼
results/total_votes.csv
results/votes_by_city.csv
results/votes_by_region.csv
```

## Estructura de Carpetas

```
hadoop/
├── Dockerfile               ← Imagen con Hadoop + Python3 + scripts
├── docker-compose.yml       ← Clúster Hadoop (4 servicios)
├── hadoop.env               ← Variables de configuración del clúster
├── run_mapreduce.sh         ← Script orquestador del pipeline
├── data/
│   ├── lima_votes.csv       ← Votos de Lima (30 registros)
│   ├── arequipa_votes.csv   ← Votos de Arequipa (25 registros)
│   └── cusco_votes.csv      ← Votos de Cusco (20 registros)
├── mapreduce/
│   ├── mapper.py            ← Mapper de Hadoop Streaming
│   ├── reducer.py           ← Reducer de Hadoop Streaming
│   └── generate_results.py  ← Genera los CSV finales
└── results/                 ← Carpeta con resultados (generada automáticamente)
    ├── total_votes.csv
    ├── votes_by_city.csv
    └── votes_by_region.csv
```

## Formato de Entrada

Cada ciudad produce un archivo CSV:

```
vote_id,city,region,candidate,party,event_time
1,Lima,Lima,Ana Torres,Blue,2026-05-29T08:01:00Z
2,Arequipa,Arequipa,Carlos Ruiz,Green,2026-05-29T08:02:00Z
3,Cusco,Cusco,Ana Torres,Blue,2026-05-29T08:03:00Z
```

## Requisitos

- **Docker Desktop** instalado y corriendo
- **4 GB de RAM** disponibles para Docker (ajusta en Docker Desktop > Settings > Resources)

## Cómo Ejecutarlo (Paso a Paso)

### Paso 1 — Abrir una terminal en la carpeta del proyecto

```powershell
cd c:\Users\LANZELOTH\Downloads\data_engineering_course_lab2-main_ugm1toyvby\data_engineering_course_lab2-main\hadoop
```

### Paso 2 — Construir y levantar el clúster

```bash
docker-compose up --build
```

Esto levanta:
- `lab2-hadoop-namenode` → Directorio HDFS (web: http://localhost:9870)
- `lab2-hadoop-datanode` → Almacén de bloques HDFS
- `lab2-hadoop-resourcemanager` → Planificador YARN (web: http://localhost:8088)
- `lab2-hadoop-nodemanager` → Ejecutor de Map y Reduce
- `lab2-vote-mapreduce` → El job que sube datos y ejecuta MapReduce

### Paso 3 — Ver los logs del job

El contenedor `vote-mapreduce` imprime todo el progreso:

```bash
docker logs -f lab2-vote-mapreduce
```

### Paso 4 — Ver los resultados

Los resultados quedan en la carpeta `results/` de tu máquina Windows:

```
hadoop/results/total_votes.csv
hadoop/results/votes_by_city.csv
hadoop/results/votes_by_region.csv
```

## Entregable Esperado

### `results/total_votes.csv`

```
candidate,total_votes,percentage
Ana Torres,39,52.0
Carlos Ruiz,36,48.0
```

### `results/votes_by_city.csv`

```
city,candidate,votes
Arequipa,Carlos Ruiz,16
Arequipa,Ana Torres,9
Cusco,Ana Torres,14
Cusco,Carlos Ruiz,6
Lima,Ana Torres,22
Lima,Carlos Ruiz,8
```

### `results/votes_by_region.csv`

```
region,candidate,votes
Arequipa,Carlos Ruiz,16
Arequipa,Ana Torres,9
Cusco,Ana Torres,14
...
```

## Interfaces Web

Una vez levantado el clúster, puedes explorar visualmente:

| URL | Descripción |
|-----|-------------|
| http://localhost:9870 | NameNode UI — ver los archivos en HDFS |
| http://localhost:8088 | YARN UI — ver el estado del job MapReduce |
| http://localhost:9864 | DataNode UI — ver los bloques almacenados |

## Comandos Útiles

```bash
# Ver los archivos cargados en HDFS
docker exec lab2-hadoop-namenode hdfs dfs -ls /user/hadoop/votes/input/

# Ver la salida del reducer en HDFS
docker exec lab2-hadoop-namenode hdfs dfs -cat /user/hadoop/votes/output/part-00000

# Limpiar y volver a ejecutar
docker-compose down
docker-compose up --build
```

## Preguntas de Discusión

### ¿Por qué HDFS divide los archivos en bloques?
HDFS divide los archivos en bloques (por defecto 128 MB) para poder distribuirlos
entre múltiples DataNodes. Esto permite procesar partes del archivo en paralelo y
hace el sistema tolerante a fallos mediante replicación de bloques.

### ¿De qué es responsable el Mapper?
El Mapper lee cada línea del input y la transforma en pares `clave → valor`.
En nuestro caso, cada línea CSV de voto se convierte en tres pares:
- `"TOTAL|Candidato" → 1`
- `"CITY|Ciudad|Candidato" → 1`
- `"REGION|Región|Candidato" → 1`

### ¿De qué es responsable el Reducer?
El Reducer recibe todos los valores para una misma clave (ya ordenados y agrupados
por Hadoop) y los agrega. En nuestro caso, suma todos los `1` para cada clave,
produciendo el conteo total de votos.

### ¿Cuándo sería Hadoop mejor que un script normal de Python?
Hadoop es mejor cuando los datos son demasiado grandes para caber en la memoria
de una sola máquina (terabytes o petabytes), cuando se necesita procesamiento
paralelo en muchos nodos, o cuando la tolerancia a fallos es crítica. Para
datasets pequeños (como los de este lab), un script Python sería más rápido y
simple.
