# Requirements – ShopEase Portfolio Project

## Software

### Mandatory
- **Python 3.9+**
  - pandas
  - numpy
  - matplotlib
  - seaborn
  - faker (for data generation only)
- **Jupyter Notebook** or VS Code with the Jupyter extension (the cleaning and EDA steps are notebooks)
- **MySQL 8.0+** (or MariaDB) + MySQL Workbench (recommended)
- **Power BI Desktop** (latest free version from Microsoft)

### Optional but helpful
- DBeaver or any SQL client
- Git

## Python Package Installation
```bash
pip install pandas numpy matplotlib seaborn faker jupyter
```

## Hardware
- Any modern laptop (8 GB RAM sufficient; 16 GB comfortable)
- ~500 MB free disk space for data + outputs

## Operating System
- Windows 10/11 (best for Power BI Desktop)
- macOS / Linux (Python + MySQL work fine; Power BI requires Windows or Power BI Service)

## Data Files
All required CSV files are already generated and placed in:
- `data/raw/` (5 source tables)
- `data/cleaned/` (7 analysis-ready tables)

No external data download is needed. To regenerate the raw data (fixed seed, `SEED = 42`), run `scripts/python/01_generate_synthetic_data.py`; it writes to `data/raw/` and must stay in the `scripts/python/` folder.