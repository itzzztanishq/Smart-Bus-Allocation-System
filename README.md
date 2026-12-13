# Intelligent Bus Allocation & Passenger Demand Prediction for PMPML, Pune

A provenance-aware decision-support system for **PMPML (Pune Mahanagar Parivahan Mahamandal Limited)** combining short-horizon stop-level demand forecasting (`15/30/60` min), OR-Tools constrained bus allocation with independent verification, human-in-the-loop dispatcher approval, an append-only audit log, and an optional grounded RAG + 3-agent AI assistant.

> [!IMPORTANT]
> **Simulated Data Notice:** Public survey sources (`JICA_2013`, `CEPT_2017`, `PKC_2024`) are sparse, multi-year snapshots kept in separate immutable tables and **never merged**. Stop-time series and fleet telemetry are **simulated** (`data_status="simulated"`) and all evaluation metrics reflect simulated runs—**not** live PMPML operational validation.

---

## System Architecture

```mermaid
flowchart LR
    RAW["Immutable Surveys (JICA 2013 / CEPT 2017 / PKC 2024)"] --> DB[("PostgreSQL / SQLite + Triggers")]
    SIM["Simulated 15-min Telemetry (data_status='simulated')"] --> ING["Ingestion & Quarantine"]
    ING --> DB
    DB --> FEAT["Causal Feature Pipeline (t' < t)"]
    FEAT --> ML["Forecast Registry (15/30/60m + Conformal Intervals)"]
    ML --> SM["Agent State Machine"]
    SM --> OPT["OR-Tools CBC MIP Allocator"]
    OPT --> VER["Independent Python Verifier"]
    VER -->|"HUMAN_REVIEW"| API["FastAPI /api/v1 (JWT + RBAC + Rate Limit)"]
    RAG["ChromaDB RAG + Read-Only Tools"] --> API
    API --> UI["Streamlit + Folium + Plotly Dashboard"]
    API -->|"Dispatcher Approve/Reject/Edit"| AUDIT[("Append-Only audit_log")]
```

---

## Repository Structure
- `backend/core/`: env-based configuration (`config.py`), JWT/bcrypt/RBAC, rate limiter, secret redaction (`security.py`)
- `backend/db/`: SQLAlchemy 2.0 models, Alembic migrations, SQLite/PostgreSQL immutability triggers
- `backend/ingestion/`: CSV/Excel validation, quarantine table, data-quality profiler
- `backend/features/`: strictly causal lag/rolling/load/weather/traffic pipeline
- `backend/ml/`: chronological splitter, seasonal-naive/Linear/RF/XGBoost models, conformal intervals, registry, drift & stale-data abstain guard
- `backend/optimization/`: OR-Tools CBC MIP allocator & independent plain-Python constraint verifier
- `backend/agents/`: explicit `AgentStateMachine`, `LLMClient`, read-only tools, ChromaDB RAG, 3-agent advisory assistant
- `backend/api/`: FastAPI `/api/v1` endpoints & OpenAPI docs
- `dashboard/`: Streamlit UI communicating exclusively with FastAPI
- `scripts/`: idempotent reference seeder, 120-day simulator, feature builder, baseline evaluator, latency benchmark, production smoke test
- `docs/` & `reports/`: assumptions, data dictionary, simulation spec, model card, test/performance/evaluation reports

---

## Quick Start (Local Development)

```bash
# 1. Setup virtualenv, dependencies, .env, and database migrations
make setup

# 2. Seed published JICA/CEPT/PKC surveys, derived Pune stops/routes, and 5 RBAC demo users
make seed

# 3. Generate simulated 120-day stop-time dataset & causal features (optional: skip if using seeded DB)
.venv/bin/python scripts/simulate_stop_time_data.py --days 120 --seed 42
.venv/bin/python scripts/build_features.py

# 4. Train & register 15/30/60m demand models
.venv/bin/python -m backend.ml.train --all

# 5. Run Backend API (port 8000) & Streamlit Dashboard (port 8501)
make run
.venv/bin/streamlit run dashboard/app.py
```

### Demo Accounts (Seeded from `.env` / `.env.example`)
| Role | Username | Default Dev Password | Capabilities |
| :--- | :--- | :--- | :--- |
| `viewer` | `viewer` | `change-me-viewer` | Read-only maps, forecasts, fleet, historical evidence, AI chat |
| `planner` | `planner` | `change-me-planner` | Upload data, generate recommendations |
| `depot_manager` | `depot_manager` | `change-me-depot` | Upload data, generate recommendations, fleet oversight |
| `dispatcher` | `dispatcher` | `change-me-dispatcher` | All planner actions + **Approve / Reject / Edit** recommendations |
| `admin` | `admin` | `change-me-admin` | Full access + **Audit Log CSV/JSON export** |

> Change all default passwords via environment variables before deploying.

---

## Verification & Documentation
- `make lint` (`ruff check` + `ruff format --check`)
- `make test` (`pytest` across `backend/tests/`)
- Reports: [TEST_REPORT.md](docs/TEST_REPORT.md), [PERFORMANCE.md](docs/PERFORMANCE.md), [forecast_evaluation.md](reports/forecast_evaluation.md), [allocation_comparison.md](reports/allocation_comparison.md), [MODEL_CARD.md](docs/MODEL_CARD.md), [RESPONSIBLE_AI.md](docs/RESPONSIBLE_AI.md), [DEPLOYMENT.md](docs/DEPLOYMENT.md)
