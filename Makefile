.PHONY: setup migrate seed test lint format run clean

# Prefer Python 3.11, fallback to Anaconda Python 3.12 or system python3
PYTHON_BIN := $(shell command -v python3.11 || (test -x /opt/anaconda3/bin/python && echo /opt/anaconda3/bin/python) || command -v python3)
VENV_DIR := .venv
VENV_PY := $(VENV_DIR)/bin/python
PY := $(shell test -x $(VENV_PY) && echo $(VENV_PY) || echo $(PYTHON_BIN))

setup:
	@test -d $(VENV_DIR) || $(PYTHON_BIN) -m venv $(VENV_DIR)
	@$(VENV_PY) -m pip install -r requirements.txt
	@$(VENV_PY) -c "import pathlib, site; pathlib.Path(site.getsitepackages()[0], 'pmpml_project.pth').write_text(str(pathlib.Path.cwd()) + '\n')"
	@test -f .env || cp .env.example .env
	@PYTHONPATH=. $(VENV_PY) -m alembic upgrade head
	@echo "Setup complete. Activate with: source $(VENV_DIR)/bin/activate"

migrate:
	@PYTHONPATH=. $(PY) -m alembic upgrade head

seed:
	@PYTHONPATH=. $(PY) scripts/seed_reference_data.py

test:
	@PYTHONPATH=. $(PY) -m pytest

lint:
	@$(PY) -m ruff check backend dashboard scripts
	@$(PY) -m ruff format --check backend dashboard scripts

format:
	@$(PY) -m ruff check --fix backend dashboard scripts
	@$(PY) -m ruff format backend dashboard scripts

run:
	@PYTHONPATH=. $(PY) -m uvicorn backend.api.main:app --host 0.0.0.0 --port 8000

clean:
	@rm -rf .pytest_cache .ruff_cache __pycache__
	@find backend dashboard scripts -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
