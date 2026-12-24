# Databricks notebook source
# DBTITLE 1,Bigdata Setup End-to-End
# MAGIC %md
# MAGIC # Bigdata Setup End-to-End
# MAGIC
# MAGIC Chuẩn bị toàn bộ dữ liệu cho dự án bigdata Healthcare Access Intelligence:
# MAGIC schema/volume streaming, bảng dân số Census 2023, và 40.000 sự kiện JSON mô phỏng.
# MAGIC
# MAGIC **Điều kiện trước** (chạy trên compute serverless):
# MAGIC - Healthcare DW (star schema) đã có trong catalog `healthcare_location`, schema `gold`
# MAGIC   (dựng bằng `notebooks/` trong repo health_location + dữ liệu gốc `Health_Center_Service.csv`).
# MAGIC - Quyền CREATE SCHEMA / VOLUME / TABLE trên catalog.
# MAGIC
# MAGIC Sau notebook này: tạo pipeline SDP từ `bigdata/pipeline/`, chạy ML `bigdata/ml/`, deploy app `bigdata/app/`.

# COMMAND ----------

# DBTITLE 1,Bước 1 — Tạo schema lakehouse + volume streaming
spark.sql("CREATE SCHEMA IF NOT EXISTS healthcare_location.lakehouse")
spark.sql("CREATE SCHEMA IF NOT EXISTS healthcare_location.default")
spark.sql("CREATE VOLUME IF NOT EXISTS healthcare_location.default.streaming")
print("OK: schema lakehouse + volume streaming sẵn sàng")

# COMMAND ----------

# DBTITLE 1,Bước 2 — Tải Census 2023 và tạo bảng dân số county
import pandas as pd

CENSUS_URL = ("https://www2.census.gov/programs-surveys/popest/datasets/"
              "2020-2023/counties/totals/co-est2023-alldata.csv")

cen = pd.read_csv(CENSUS_URL)                # không cần API key
cen = cen[cen["SUMLEV"] == 50].copy()        # SUMLEV=50: chỉ dòng cấp county (3.144 county)
print(f"Census county rows: {len(cen)}")

census_df = pd.DataFrame({
    "state_fips": cen["STATE"].astype(int).astype(str).str.zfill(2),
    "county_fips3": cen["COUNTY"].astype(int).astype(str).str.zfill(3),
    "state_name": cen["STNAME"],
    "county_name": cen["CTYNAME"],
    "population_2023": cen["POPESTIMATE2023"].astype("int64"),
})

(spark.createDataFrame(census_df)
 .write.mode("overwrite")
 .saveAsTable("healthcare_location.gold.census_population_counties"))
print(f"Đã ghi {len(census_df)} dòng vào healthcare_location.gold.census_population_counties")

# COMMAND ----------

# DBTITLE 1,Bước 3 — Sinh 40.000 sự kiện streaming JSON (8 batch x 5.000)
import json, random, os, datetime
import numpy as np
import pandas as pd

random.seed(42)
np.random.seed(42)

# Site gốc lấy từ DW thật (fact join dims), 1 dòng = 1 cặp (center, location) — trùng khớp
# với KEYS của Auto CDC trong silver_events.sql
base = (spark.sql("""
    SELECT h.HealthCenterNumber, h.HealthCenterName,
           l.LocationID, l.SiteAddress, l.SiteCity,
           l.StateAbbreviation AS SiteStateAbbreviation,
           l.StateName, l.CountyName, l.CountyFIPS, l.StateFIPSCode,
           l.Latitude, l.Longitude,
           f.OperatingHoursPerWeek
    FROM healthcare_location.gold.fact_health_center_schedule f
    JOIN healthcare_location.gold.dim_health_center h ON f.HealthCenterID = h.HealthCenterID
    JOIN healthcare_location.gold.dim_location l ON f.LocationID = l.LocationID
    WHERE f.DateID IS NOT NULL
""").dropDuplicates(["HealthCenterNumber", "LocationID"]).toPandas())
print(f"Base sites: {len(base)}")

# Bản streaming gốc chỉ phủ ~8.370 site (1.300 centers) — lấy mẫu cùng quy mô,
# cố định random_state=42 để tái lập (đã đo: ~1.390 centers, gold ~1.800 county).
base = base.sample(n=8370, random_state=42).reset_index(drop=True)
print(f"Sampled sites: {len(base)}")

VOL_DIR = "/Volumes/healthcare_location/default/streaming/incoming_flat"
try:
    os.makedirs(VOL_DIR, exist_ok=True)
except Exception as e:
    print(f"Không tạo được folder qua FUSE ({e}) — hãy tạo folder incoming_flat "
          f"trong volume healthcare_location.default.streaming bằng Catalog Explorer UI rồi chạy lại cell này.")

N_BATCHES, N_PER_BATCH = 8, 5000
START = datetime.datetime(2026, 12, 23, 8, 0, 0)
# Tên file có timestamp để chạy lại KHÔNG ghi đè batch cũ (tránh Auto Loader ingest 2 lần cùng path)
RUN_TAG = datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%d_%H%M%S")

def nz(v):
    """NaN/None -> None: json.dumps(NaN) sẽ ghi token NaN không hợp lệ trong JSON."""
    return None if v is None or (isinstance(v, float) and pd.isna(v)) else v

def rec(row, event_type, hours, county, seq):
    return {
        "event_id": f"evt_{seq:07d}",
        "batch_id": 0,  # gán khi ghi file
        "event_type": event_type,
        "HealthCenterNumber": nz(row.HealthCenterNumber),
        "HealthCenterName": nz(row.HealthCenterName),
        "LocationID": nz(row.LocationID),
        "SiteAddress": nz(row.SiteAddress),
        "SiteCity": nz(row.SiteCity),
        "SiteStateAbbreviation": nz(row.SiteStateAbbreviation),
        "StateName": nz(row.StateName),
        "CountyName": county,
        "CountyFIPS": int(row.CountyFIPS) if pd.notna(row.CountyFIPS) else None,
        "StateFIPSCode": nz(row.StateFIPSCode),
        "Latitude": float(row.Latitude) if pd.notna(row.Latitude) else None,
        "Longitude": float(row.Longitude) if pd.notna(row.Longitude) else None,
        "OperatingHoursPerWeek": hours,
        "ScopeDate": "2026-12-23",
        "event_time": (START + datetime.timedelta(seconds=seq)).isoformat(),
    }

events = []
seq = 0

# (a) INSERT lần đầu cho mọi site gốc (khởi tạo trạng thái mới nhất mỗi site)
for row in base.itertuples():
    hours = float(row.OperatingHoursPerWeek) if pd.notna(row.OperatingHoursPerWeek) else None
    county = row.CountyName if pd.notna(row.CountyName) else None
    events.append(rec(row, "INSERT", hours, county, seq))
    seq += 1

# (b) Phần còn lại: UPDATE jitter giờ làm việc + ~0,5% dữ liệu bẩn
n_rest = N_BATCHES * N_PER_BATCH - len(events)
idx = np.random.randint(0, len(base), n_rest)
for row in base.iloc[idx].itertuples():
    base_h = row.OperatingHoursPerWeek if pd.notna(row.OperatingHoursPerWeek) else 40.0
    hours = round(float(base_h) * random.uniform(0.9, 1.1), 1)
    county = row.CountyName if pd.notna(row.CountyName) else None
    if random.random() < 0.005:      # bẩn: giờ âm -> bronze DROP ROW
        hours = -round(random.uniform(1, 10), 1)
    if random.random() < 0.005:      # bẩn: thiếu county -> bronze WARN
        county = None
    events.append(rec(row, "UPDATE", hours, county, seq))
    seq += 1

random.shuffle(events)
print(f"Tổng events: {len(events)}")

# (c) Ghi 8 file JSON PHẲNG đơn lẻ (JSON-lines).
# KHÔNG dùng spark df.write.json(...) — nó tạo THƯ MỤC cùng tên khiến reader lỗi UNABLE_TO_INFER_SCHEMA.
for b in range(1, N_BATCHES + 1):
    chunk = events[(b - 1) * N_PER_BATCH: b * N_PER_BATCH]
    for e in chunk:
        e["batch_id"] = b
    path = f"{VOL_DIR}/run_{RUN_TAG}_batch_{b:02d}.json"
    with open(path, "wb") as fh:
        fh.write("\n".join(json.dumps(e, ensure_ascii=False) for e in chunk).encode("utf-8"))
        fh.flush()
    print(f"{path}: {len(chunk)} events")

# COMMAND ----------

# DBTITLE 1,Bước 4 — Kiểm chứng dữ liệu đã sinh
check = spark.read.format("json").load(VOL_DIR)
print(f"Tổng events đọc lại được: {check.count()}")
display(check.groupBy("event_type").count())
display(check.groupBy("batch_id").count().orderBy("batch_id"))

# COMMAND ----------

# MAGIC %md
# MAGIC ## Bước tiếp theo
# MAGIC 1. Tạo Lakeflow SDP pipeline `healthcare-access-streaming`: catalog `healthcare_location`,
# MAGIC    source code = thư mục chứa 3 file SQL trong `bigdata/pipeline/` (globs `bronze/**`, `silver/**`, `gold/**`).
# MAGIC 2. Chạy update pipeline -> bronze (kỳ vọng ~39.800 dòng sau khi drop ~0,5% bẩn),
# MAGIC    silver (~8.370 site mới nhất), gold `healthcare_access_summary_v2` (~1.800 county;
# MAGIC    đã đo với random_state=42 — khác số 1.614 của bản gốc vì sample khác).
# MAGIC 3. Import `bigdata/ml/ml_healthcare_desert_training.py` làm notebook rồi chạy (train + ghi bảng predictions).
# MAGIC 4. Deploy app từ `bigdata/app/` qua Databricks Apps (set `DW_WAREHOUSE_ID` trong `app.yaml`,
# MAGIC    cấp quyền UC cho app service principal bằng UUID).

# COMMAND ----------

