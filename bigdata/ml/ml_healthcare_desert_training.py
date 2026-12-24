# Databricks notebook source
# DBTITLE 1,ML Healthcare Desert Training
# MAGIC %md
# MAGIC # ML Healthcare Desert Training
# MAGIC
# MAGIC Huấn luyện RandomForest (Spark ML) phân loại **healthcare desert** theo county: nhãn `access_score < 25`. Đọc từ `healthcare_location.gold.healthcare_access_summary_v2`, ghi dự báo vào `healthcare_location.gold.county_access_ml_predictions` (bảng mà app healthcare-access-intelligence đang dùng — chạy lại cell cuối sẽ OVERWRITE bảng này).

# COMMAND ----------

# DBTITLE 1,Config + đọc dữ liệu gold
import mlflow
from pyspark.ml import Pipeline
from pyspark.ml.feature import Imputer, VectorAssembler
from pyspark.ml.classification import RandomForestClassifier
from pyspark.ml.evaluation import BinaryClassificationEvaluator, MulticlassClassificationEvaluator
from pyspark.sql import functions as F

SOURCE_TABLE = "healthcare_location.gold.healthcare_access_summary_v2"
PREDICTIONS_TABLE = "healthcare_location.gold.county_access_ml_predictions"
MLFLOW_EXPERIMENT = "healthcare-access-ml"
DESERT_THRESHOLD = 25.0
SEED = 42

FEATURE_COLS = ["centers", "locations", "avg_hours_per_week",
                "missing_hours_pct", "population_2023", "centers_per_100k"]

df = spark.table(SOURCE_TABLE)
print(f"Rows in {SOURCE_TABLE}: {df.count()}")

# COMMAND ----------

# DBTITLE 1,Chuẩn bị features + nhãn
# Nhãn: access_score < 25 = healthcare desert (1), còn lại 0
# Feature dạng decimal trong MV -> cast double; giá trị thiếu median-impute
ml_df = df.select(
    "county_label",
    *[F.col(c).cast("double").alias(c) for c in FEATURE_COLS],
    F.when(F.col("access_score") < DESERT_THRESHOLD, 1).otherwise(0).alias("label"),
)

print("Phân bố nhãn (1 = desert):")
display(ml_df.groupBy("label").count())

imputer = Imputer(inputCols=FEATURE_COLS, outputCols=FEATURE_COLS).setStrategy("median")
assembler = VectorAssembler(inputCols=FEATURE_COLS, outputCol="features")

# COMMAND ----------

# DBTITLE 1,Train + đánh giá RandomForest
train, test = ml_df.randomSplit([0.8, 0.2], seed=SEED)

rf = RandomForestClassifier(numTrees=100, seed=SEED, labelCol="label", featuresCol="features")
pipeline = Pipeline(stages=[imputer, assembler, rf])
model = pipeline.fit(train)

pred = model.transform(test)
auc = BinaryClassificationEvaluator(labelCol="label", rawPredictionCol="rawPrediction").evaluate(pred)
accuracy = MulticlassClassificationEvaluator(labelCol="label", metricName="accuracy").evaluate(pred)
f1 = MulticlassClassificationEvaluator(labelCol="label", metricName="f1").evaluate(pred)

print(f"Test AUC: {auc:.4f} | Accuracy: {accuracy:.4f} | F1: {f1:.4f}")
display(pred.groupBy("label", "prediction").count())

# COMMAND ----------

# DBTITLE 1,Log MLflow
# Trên compute serverless, log_model SparkML cần env MLFLOW_DFS_TMP trỏ tới
# UC Volume ghi được, ví dụ (bỏ comment nếu chưa set):
# import os
# os.environ["MLFLOW_DFS_TMP"] = "/Volumes/healthcare_location/default/mlflow_tmp"

mlflow.set_experiment(MLFLOW_EXPERIMENT)
with mlflow.start_run() as run:
    mlflow.log_params({"num_trees": 100, "seed": SEED,
                        "desert_threshold": DESERT_THRESHOLD,
                        "features": ",".join(FEATURE_COLS)})
    mlflow.log_metric("test_auc", auc)
    mlflow.log_metric("test_accuracy", accuracy)
    mlflow.log_metric("test_f1", f1)
    mlflow.sparkml.log_model(model.stages[-1], "model")
    print(f"MLflow run id: {run.info.run_id}")

# COMMAND ----------

# DBTITLE 1,Ghi bảng dự báo
# Dự báo toàn bộ county. Cột probability là VectorUDT: element_at/vector_to_array
# lỗi trên Spark Connect này -> extract P(desert)=v[1] phía pandas.
# LƯU Ý: cell này OVERWRITE bảng county_access_ml_predictions mà app đang đọc.
pred_all = model.transform(ml_df).select("county_label", "prediction", "probability")
pdf = pred_all.toPandas()
pdf["ml_class"] = pdf["prediction"].astype(int)
pdf["ml_desert_prob"] = pdf["probability"].apply(
    lambda v: float(v[1]) if v is not None and len(v) == 2 else 0.0
)

out = spark.createDataFrame(pdf[["county_label", "ml_class", "ml_desert_prob"]])
out.write.mode("overwrite").saveAsTable(PREDICTIONS_TABLE)
print(f"Đã ghi {out.count()} dòng vào {PREDICTIONS_TABLE}")
display(out.groupBy("ml_class").count())

# COMMAND ----------

