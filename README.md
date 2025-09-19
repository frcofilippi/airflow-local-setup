# Apache Airflow Local Development Setup Guide

This guide provides comprehensive instructions for setting up Apache Airflow locally for development work.

## 🎯 Overview

Apache Airflow offers **two main approaches** for local development:

1. **Local Virtual Environment** (recommended for most development work)
2. **Breeze Containerized Environment** (for comprehensive testing and CI replication)

## 📋 Prerequisites and System Requirements

### System Requirements

- **Python**: 3.10, 3.11, 3.12, or 3.13 (avoid system Python or Homebrew Python)
- **Operating System**: macOS, Linux (POSIX-compliant), or Windows via WSL2
- **Memory**: At least 4GB RAM (for Breeze environment)
- **Storage**: At least 40GB disk space (for Breeze environment)
- **CPU**: At least 2 cores (for Breeze environment)

### Required Software

- **uv** (recommended) or **pyenv** for Python version management
- **Docker** and **Docker Compose** (for Breeze environment)
- **Git** for version control
- **System packages** (varies by OS):
  - **macOS**: `brew install libxml2 graphviz`
  - **Ubuntu/Debian**: `sudo apt install openssl sqlite3 default-libmysqlclient-dev libmysqlclient-dev postgresql libxml2-utils`

## 🚀 Approach 1: Local Virtual Environment with uv (Recommended)

This is the **fastest and most IDE-friendly** approach for development.

### Step 1: Install uv

```bash
# Install uv (follow official instructions at https://docs.astral.sh/uv/getting-started/installation/)
curl -LsSf https://astral.sh/uv/install.sh | sh

# For macOS, increase file descriptor limit
echo "ulimit -n 2048" >> ~/.zshrc  # or ~/.bashrc
source ~/.zshrc
```

### Step 2: Clone and Setup Project

```bash
# Clone your fork of Airflow
git clone https://github.com/YOUR_USERNAME/airflow.git
cd airflow

# Create and sync virtual environment (uv will auto-install Python if needed)
uv sync

# For working on specific providers only:
# uv sync --package apache-airflow-providers-amazon

# For all packages (comprehensive setup):
# uv sync --all-packages
```

### Step 3: Set Environment Variables

```bash
export AIRFLOW_HOME=~/airflow
export PYTHONPATH="${PYTHONPATH}:$(pwd)/airflow-core/src"
```

### Step 4: Initialize Airflow Database

```bash
# Activate the virtual environment
source .venv/bin/activate

# Initialize the database
airflow db init

# Create admin user
airflow users create \
    --username admin \
    --firstname Admin \
    --lastname User \
    --role Admin \
    --email admin@example.org
```

### Step 5: Start Airflow Services

```bash
# Start in standalone mode (easiest for development)
airflow standalone

# Or start services separately:
# airflow scheduler &
# airflow webserver --port 8080
```

### Step 6: Access Airflow

- **Web UI**: <http://localhost:8080>
- **Credentials**: admin/admin (from standalone mode) or your created user

## 🐳 Approach 2: Breeze Containerized Environment

This provides a **consistent, CI-like environment** with all integrations.

### Step 1: Install Breeze

```bash
# Install breeze using uv
uv tool install -e ./dev/breeze

# Setup autocomplete
breeze setup autocomplete
```

### Step 2: Initialize Breeze Environment

```bash
# First time setup (may take a while)
breeze --python 3.10 --backend postgres

# Compile UI assets if needed
breeze compile-ui-assets
```

### Step 3: Setup Database and User

```bash
# Inside Breeze container
airflow db reset

airflow users create \
    --username admin \
    --firstname Admin \
    --lastname User \
    --role Admin \
    --email admin@example.org
```

### Step 4: Start Airflow with Breeze

```bash
# Start all services in tmux
breeze start-airflow

# Access via:
# - Web UI: http://localhost:28080
# - Database: localhost:25433 (postgres/airflow)
# - SSH: ssh -p 12322 airflow@localhost
```

### Step 5: Stop Breeze

```bash
# Stop services
stop_airflow  # (if started with breeze start-airflow)
exit

# Stop containers
breeze down
```

## 🧪 Testing and Development Workflow

### Running Tests

#### Local Environment Tests

```bash
# Activate virtual environment
source .venv/bin/activate

# Run specific test files
pytest tests/utils/test_dates.py

# Run tests with coverage
pytest tests/ --cov=airflow
```

#### Breeze Environment Tests

```bash
# Inside Breeze container
pytest tests/utils/test_dates.py

# Run comprehensive test suites
breeze --backend postgres --python 3.10 --db-reset testing tests --test-type All

# Run specific test types
breeze --backend postgres --python 3.10 --db-reset testing tests --test-type Core

# Run integration tests
breeze --backend postgres --python 3.10 --db-reset testing tests --test-type All --integration mongo
```

### Development Commands

```bash
# Check code style and run static analysis
prek --all-files

# Run specific hooks
prek black --files airflow-core/src/airflow/utils/decorators.py

# Build documentation
uv run --group docs build-docs
```

## 🔧 Code Quality Tools and Pre-commit Hooks

### Install and Setup Prek (Pre-commit Hooks)

```bash
# Install prek
uv tool install prek

# Install system dependencies
# macOS:
brew install libxml2

# Ubuntu/Debian:
sudo apt install libxml2-utils

# Setup pre-commit hooks
cd ~/Projects/airflow
prek install  # Enables automatic checks on commit

# Run all checks manually
prek --all-files

# Run checks on specific files
prek --files airflow-core/src/airflow/utils/decorators.py

# Run specific hook
prek black --files airflow-core/src/airflow/utils/decorators.py

# Disable hooks (if needed)
prek uninstall
```

### Key Quality Checks

- **Black**: Code formatting
- **Ruff**: Linting and import sorting
- **License checks**: Ensure Apache license headers
- **Spell checking**: Documentation and comments
- **Security checks**: Detect potential vulnerabilities

## 📁 Project Structure Understanding

```
airflow/
├── airflow-core/          # Core Airflow functionality
├── providers/             # Provider packages (AWS, GCP, etc.)
├── task-sdk/             # Task SDK for external task execution
├── contributing-docs/     # Development documentation
├── dev/breeze/           # Breeze development environment
├── scripts/              # Development and build scripts
├── tests/                # Test suite
└── pyproject.toml        # Project configuration and dependencies
```

## 🎯 Recommended Development Workflow

1. **Start with Local Environment**: Use `uv sync` for day-to-day development
2. **Use Breeze for Integration**: Test with databases, external services
3. **Run Quality Checks**: Always run `prek --all-files` before committing
4. **Test Thoroughly**: Run relevant tests in both environments
5. **Follow Git Workflow**: Keep branches rebased, write good commit messages

## 🚨 Common Gotchas

- **File Descriptor Limit**: macOS users need `ulimit -n 2048`
- **Python Version**: Avoid system Python; use uv-managed Python
- **Memory Requirements**: Breeze needs significant resources
- **Database Initialization**: Always run `airflow db reset` in new environments
- **UI Assets**: May need `breeze compile-ui-assets` for UI development

## 📚 Quick Start Checklist

### For Local Development (Recommended)

- [ ] Install uv: `curl -LsSf https://astral.sh/uv/install.sh | sh`
- [ ] Set file descriptor limit: `echo "ulimit -n 2048" >> ~/.zshrc`
- [ ] Clone project: `git clone https://github.com/YOUR_USERNAME/airflow.git`
- [ ] Setup environment: `cd airflow && uv sync`
- [ ] Set environment variables: `export AIRFLOW_HOME=~/airflow`
- [ ] Activate venv: `source .venv/bin/activate`
- [ ] Initialize DB: `airflow db init`
- [ ] Create user: `airflow users create --username admin --role Admin --email admin@example.org`
- [ ] Start Airflow: `airflow standalone`
- [ ] Access UI: <http://localhost:8080>

### For Breeze Development

- [ ] Install Docker and Docker Compose
- [ ] Install Breeze: `uv tool install -e ./dev/breeze`
- [ ] Setup autocomplete: `breeze setup autocomplete`
- [ ] Initialize environment: `breeze --python 3.10 --backend postgres`
- [ ] Setup database: `airflow db reset`
- [ ] Create user: `airflow users create --username admin --role Admin --email admin@example.org`
- [ ] Start services: `breeze start-airflow`
- [ ] Access UI: <http://localhost:28080>

### Code Quality Setup

- [ ] Install prek: `uv tool install prek`
- [ ] Install system deps: `brew install libxml2` (macOS) or `sudo apt install libxml2-utils` (Ubuntu)
- [ ] Setup hooks: `prek install`
- [ ] Test setup: `prek --all-files`

## 🔗 Additional Resources

- [Contributing Documentation](../contributing-docs/README.rst)
- [Local Virtualenv Guide](../contributing-docs/07_local_virtualenv.rst)
- [Contributors Quick Start](../contributing-docs/03_contributors_quick_start.rst)
- [Breeze Documentation](../dev/breeze/doc/README.rst)
- [Testing Guide](../contributing-docs/09_testing.rst)

## 💡 Tips for Success

1. **Start Simple**: Begin with the local virtualenv approach
2. **Read the Docs**: The contributing-docs/ folder has comprehensive guides
3. **Use the Community**: Join the Apache Airflow Slack for help
4. **Test Early**: Run tests frequently during development
5. **Follow Conventions**: Use the existing code style and patterns

---

**Happy coding! 🚀**

This guide should get you up and running with Apache Airflow development. Choose the approach that best fits your needs and don't hesitate to refer back to the official documentation for more detailed information.
