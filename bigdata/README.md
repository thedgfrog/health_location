# Big Data Project: Healthcare Access Intelligence

Dự án big data end-to-end trên nền healthcare data warehouse (catalog `healthcare_location`): streaming ingestion → Lakeflow Spark Declarative Pipeline → Machine Learning → Web app trực quan hoá.

**Mục tiêu:** đo điểm truy cập y tế theo HUYỆN (county), phát hiện vùng thiếu dịch vụ (healthcare desert) bằng cả luật thống kê lẫn mô hình ML, hiển thị trên bản đồ tương tác.

## Kiến trúc tổng thể

```
Volume streaming (JSON, 40.000 events) + Census POPEST 2023
        -> SDP bronze_events (STREAM, expectations lọc dữ liệu bẩn)
        -> SDP silver_events (AUTO CDC, SCD TYPE 1)
        -> SDP gold.healthcare_access_summary_v2 (MV, join Census + dim_location)
        -> ML county_access_ml_predictions (RandomForest, Spark ML + MLflow)
        -> Flask app (Databricks Apps) truy vấn SQL warehouse qua databricks-sdk
        -> UI Leaflet map + stat cards + bảng Healthcare Deserts + chi tiết huyện
```

## Cấu trúc thư mục

```
bigdata/
├── pipeline/          # Lakeflow Spark Declarative Pipeline (SDP)
│   ├── bronze_events.sql       # STREAM read_files JSON, DROP giờ âm / WARN thiếu county
│   ├── silver_events.sql       # AUTO CDC KEYS(HealthCenterNumber, LocationID)
│   │                           # SEQUENCE BY event_time, SCD TYPE 1
│   └── gold_access_summary.sql # MV grain county: access_score, per-100k, dân số
├── app/               # Databricks App "healthcare-access-intelligence"
│   ├── app.py                 # Flask backend, statement_execution qua databricks-sdk
│   ├── app.yaml               # env DW_WAREHOUSE_ID (SQL warehouse)
│   ├── requirements.txt       # flask + databricks-sdk
│   ├── templates/index.html   # UI tiếng Việt: Leaflet map, stat cards, bảng desert
│   └── BIG_DATA_REPORT.txt    # Báo cáo end-to-end đầy đủ của dự án
├── setup/            # Notebook setup dữ liệu end-to-end (chạy trước tiên)
│   └── 00_setup_end_to_end.py # Census 2023 (SUMLEV=50) + sinh 40.000 event
│                               # streaming JSON vào volume, kèm kiểm chứng
└── ml/                # Machine Learning
    └── ml_healthcare_desert_training.py  # Notebook source (dạng .py):
                                           # RandomForest 100 cây phân loại desert
```

## Thành phần chính

### 1. Pipeline SDP `healthcare-access-streaming`

- Nguồn: 8 batch file × 5.000 = 40.000 sự kiện JSON mô phỏng HRSA/CDC (70% UPDATE jitter giờ, 30% INSERT, ~0,5% dữ liệu bẩn) trong volume `healthcare_location.default.streaming`.
- Bronze `lakehouse.bronze_events`: 39.336 dòng (đã loại ~664 dòng bẩn).
- Silver `lakehouse.silver_events`: 8.371 dòng, trạng thái mới nhất mỗi site (1.300 centers).
- Gold `gold.healthcare_access_summary_v2`: 1.614 dòng county — join dân số Census 2023, `centers_per_100k`, vùng HHS, `access_score` (có thành phần 0,15 theo per-100k).

### 2. ML — phân loại healthcare desert

- Notebook `ml/ml_healthcare_desert_training.py` (import vào Databricks dạng notebook source).
- Nhãn: `access_score < 25` = desert. Features: centers, locations, avg_hours_per_week, missing_hours_pct, population_2023, centers_per_100k (median-impute).
- RandomForest 100 cây — Test AUC 0,9986, accuracy/F1 ~97,9%.
- Kết quả ghi vào `gold.county_access_ml_predictions` (1.614 dòng; 372 huyện desert theo ML).

### 3. App `healthcare-access-intelligence` (Databricks Apps)

- Flask + databricks-sdk, chạy SQL qua SQL warehouse; chống SQL injection bằng escape nháy đơn + clamp limit.
- Endpoints: `/api/options` (58 bang + 10 vùng HHS), `/api/summary` (bản đồ + stat cards), `/api/deserts` (top-N điểm thấp nhất), `/api/county` (chi tiết).
- UI: bản đồ circleMarker theo centroid county, màu theo access_score (>=75 xanh đậm → <25 đỏ), badge ML Desert/OK.

## Cách chạy (trên Databricks)

0. **Điều kiện trước**: healthcare DW (star schema trong `healthcare_location.gold`) phải đã dựng — dùng `notebooks/` trong repo này + dữ liệu gốc `Health_Center_Service.csv` (không commit kèm repo).
1. **Setup dữ liệu**: import `setup/00_setup_end_to_end.py` làm notebook rồi chạy trên compute serverless — tạo schema/volume, tải bảng dân số Census 2023 (SUMLEV=50) và sinh 40.000 event streaming JSON (8 batch) vào volume, có cell kiểm chứng.
2. **Pipeline**: tạo Lakeflow SDP pipeline với 3 file SQL trong `pipeline/` (globs `bronze/**`, `silver/**`, `gold/**`), catalog `healthcare_location`, nguồn streaming volume như trên.
3. **ML**: import `ml/ml_healthcare_desert_training.py` làm notebook và chạy trên compute serverless (lưu ý env `MLFLOW_DFS_TMP` trỏ tới UC Volume khi log Spark ML model; cell cuối OVERWRITE bảng predictions).
4. **App**: tạo Databricks App từ thư mục `app/`, set `DW_WAREHOUSE_ID` trong `app.yaml`, cấp quyền `USE_CATALOG` + `USE_SCHEMA` + `SELECT` trên catalog/schema cho app service principal (dùng UUID, không dùng display name).

Chi tiết đầy đủ (số liệu, bài học triển khai, lỗi đã gặp & cách sửa): xem `app/BIG_DATA_REPORT.txt`.
