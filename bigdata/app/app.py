import os

from databricks.sdk import WorkspaceClient
from flask import Flask, jsonify, render_template, request

app = Flask(__name__)


@app.errorhandler(RuntimeError)
def handle_runtime_error(e):
    return jsonify({"error": str(e)}), 502


WAREHOUSE_ID = os.environ.get("DW_WAREHOUSE_ID", "ed191c060d34a561")

w = WorkspaceClient()

CATALOG = "healthcare_location"
SUMMARY_TABLE = f"{CATALOG}.gold.healthcare_access_summary_v2"
ML_PRED_TABLE = f"{CATALOG}.gold.county_access_ml_predictions"

DEFAULT_DESERTS_LIMIT = 20
MAX_DESERTS_LIMIT = 100


def run_sql(sql: str):
    """Execute SQL on the SQL warehouse and return (columns, rows-as-lists)."""
    res = w.statement_execution.execute_statement(
        statement=sql,
        warehouse_id=WAREHOUSE_ID,
        wait_timeout="50s",
    )
    # res.status.state is an ENUM; compare its .value, never the raw object.
    state = getattr(res.status.state, "value", res.status.state)
    if state != "SUCCEEDED":
        raise RuntimeError(
            f"Query failed: {state}: {getattr(res.status, 'error', None)}"
        )
    manifest_cols = res.manifest.schema.columns
    columns = [c.name for c in manifest_cols]

    def conv(v, type_text):
        # data_array cells are RAW values (NULL -> None), not JSON-encoded.
        if v is None:
            return None
        s = str(v)
        if s == "":
            return None
        t = (type_text or "").lower()
        try:
            if "double" in t or "float" in t or "decimal" in t:
                return float(s)
            if "int" in t or "long" in t or "bigint" in t:
                return int(float(s))
        except ValueError:
            return s
        return s

    rows = []
    if res.result and res.result.data_array:
        for arr in res.result.data_array:
            rows.append([conv(v, c.type_text) for v, c in zip(arr, manifest_cols)])
    return columns, rows


def sql_str(value: str) -> str:
    """Safely quote a user-supplied string for a SQL literal."""
    return "'" + str(value).replace("'", "''") + "'"


@app.route("/")
def index():
    return render_template("index.html")


@app.route("/api/options")
def options():
    """Filter dropdowns: states and HHS regions from the summary table."""
    state_sql = (
        f"SELECT DISTINCT StateName, SiteStateAbbreviation AS StateAbbreviation FROM {SUMMARY_TABLE} "
        "WHERE StateName IS NOT NULL ORDER BY StateName"
    )
    region_sql = (
        f"SELECT DISTINCT HHSRegionCode, HHSRegionName FROM {SUMMARY_TABLE} "
        "WHERE HHSRegionCode IS NOT NULL ORDER BY HHSRegionCode"
    )
    _, state_rows = run_sql(state_sql)
    _, region_rows = run_sql(region_sql)
    return jsonify(
        {
            "states": [
                {"abbr": r[1], "name": r[0]} for r in state_rows if r[0]
            ],
            "regions": [
                {"code": r[0], "name": r[1]} for r in region_rows if r[0]
            ],
        }
    )


@app.route("/api/summary")
def summary():
    """All counties for the map + client-side stats."""
    sql = f"""
    SELECT
        s.StateName,
        s.SiteStateAbbreviation AS StateAbbreviation,
        s.CountyName,
        s.county_label,
        s.HHSRegionCode,
        s.HHSRegionName,
        s.locations,
        s.centers,
        s.population_2023,
        s.centers_per_100k,
        s.avg_hours_per_week,
        s.missing_hours_pct,
        s.centroid_lat,
        s.centroid_lng,
        s.access_score,
        m.ml_class,
        m.ml_desert_prob
    FROM {SUMMARY_TABLE} s
    LEFT JOIN {ML_PRED_TABLE} m ON s.county_label = m.county_label
    """
    columns, rows = run_sql(sql)
    counties = [dict(zip(columns, r)) for r in rows]
    mappable = [c for c in counties if c.get("centroid_lat") is not None]
    return jsonify({"count": len(counties), "counties": mappable})


@app.route("/api/deserts")
def deserts():
    """Bottom-N counties by access_score (potential healthcare deserts)."""
    state = request.args.get("state", "").strip()
    region = request.args.get("region", "").strip()
    try:
        limit = int(request.args.get("limit", DEFAULT_DESERTS_LIMIT))
    except ValueError:
        limit = DEFAULT_DESERTS_LIMIT
    limit = max(1, min(limit, MAX_DESERTS_LIMIT))

    conditions = []
    if state:
        conditions.append(f"s.SiteStateAbbreviation = {sql_str(state)}")
    if region:
        conditions.append(f"s.HHSRegionCode = {sql_str(region)}")
    where = ("WHERE " + " AND ".join(conditions)) if conditions else ""

    sql = f"""
    SELECT
        s.county_label,
        s.StateName,
        s.CountyName,
        s.centers,
        s.locations,
        s.population_2023,
        s.centers_per_100k,
        s.avg_hours_per_week,
        s.missing_hours_records,
        s.schedule_records,
        s.missing_hours_pct,
        s.access_score,
        s.centroid_lat,
        s.centroid_lng,
        m.ml_class,
        m.ml_desert_prob
    FROM {SUMMARY_TABLE} s
    LEFT JOIN {ML_PRED_TABLE} m ON s.county_label = m.county_label
    {where}
    ORDER BY s.access_score ASC, s.centers ASC, s.locations ASC
    LIMIT {limit}
    """
    columns, rows = run_sql(sql)
    results = [dict(zip(columns, r)) for r in rows]
    return jsonify({"count": len(results), "limit": limit, "results": results})


@app.route("/api/county")
def county():
    """Full detail for one county by county_label."""
    label = request.args.get("label", "").strip()
    if not label:
        return jsonify({"error": "Thiếu tham số label"}), 400
    sql = f"""
    SELECT *
    FROM {SUMMARY_TABLE}
    WHERE county_label = {sql_str(label)}
    LIMIT 1
    """
    columns, rows = run_sql(sql)
    if not rows:
        return jsonify({"error": "Không tìm thấy county"}), 404
    return jsonify({"county": dict(zip(columns, rows[0]))})


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.environ.get("PORT", "8080")))
