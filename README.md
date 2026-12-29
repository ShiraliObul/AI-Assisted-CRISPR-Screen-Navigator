
# AI-Assisted CRISPR Screen Navigator

An interactive **R Shiny application for exploring, visualizing, and interpreting gene- and sgRNA-level results** from the GSE302623 in vivo CRISPR screen in mouse KPC tumors.

The application combines interactive CRISPR screen data exploration with an **LLM-powered AI assistant**, providing a convenient interface for examining candidate genes, comparing screening results, and asking questions about the data.

## 🚀 Live Application

**[Launch the CRISPR Screen Explorer](https://01a2c0c5-f2ee-0a9c-b8b0-a76cc68e3280.share.connect.posit.cloud)**

---

## Overview

CRISPR screening experiments generate large datasets that can be challenging to explore and interpret. This project provides an interactive interface for navigating preprocessed CRISPR screening results at both the gene and sgRNA levels.

The application is built around the GSE302623 dataset and enables users to examine gene-level effects, investigate guide-level variability, compare experimental contrasts, and export selected results.

An integrated AI assistant extends the application with a natural-language interface for asking questions about CRISPR screening results.

## Key Features

### 1. Interactive Gene-Level Analysis

- Visualize gene-level log2 fold changes using interactive selections.
- Identify enriched and depleted candidate genes.
- Automatically display the strongest candidates when no genes are selected.
- Select individual genes or multiple genes for focused exploration.
- Examine ranked results using available statistical measures, including FDR.

### 2. sgRNA-Level Analysis

- Explore individual guide-level log2 fold changes.
- Visualize the distribution of sgRNA effects for each gene.
- Examine variability and consistency among guides targeting the same gene.
- Optionally overlay individual guide-level observations.

### 3. Contrast-Based Exploration

- Switch between available experimental contrasts.
- Compare gene-level and sgRNA-level results across contrasts.
- Focus on genes of interest or automatically display the strongest candidates.

**Note:** The two available contrasts are reciprocal comparisons of the same tumors, so their effect directions are expected to mirror one another.

### 4. Results Tables and Data Export

- Browse filtered gene-level or sgRNA-level results.
- Review statistical results, including log2 fold change and FDR.
- Export the currently displayed results as CSV files for downstream analysis.

### 5. LLM-Powered CRISPR AI Assistant

The application includes a natural-language AI assistant designed to make CRISPR screen results easier to explore.

Users can ask questions such as:

- Which genes have the strongest enrichment signals?
- Which candidate genes should I investigate further?
- How should I interpret positive and negative log2 fold changes?
- What is the difference between gene-level and sgRNA-level effects?

The AI assistant is connected to a separate Python backend through a REST API.

The AI integration uses:
- **Agno** – AI agent framework.
- **FastAPI** – Python backend and REST API.
- **LLM API** – Language-model integration for natural-language question answering.
- **R Shiny / httr2** – Communication between the Shiny frontend and Python backend.

AI-generated responses are intended to support exploratory analysis and hypothesis generation. They should be independently checked against the underlying screening data and relevant biological literature.

---

## Application Architecture

The project uses a two-component architecture:

```text
                  User
                   |
                   v
          R Shiny Application
             (app.R)
                   |
          Interactive CRISPR
           Data Exploration
                   |
                   v
          AI Assistant Interface
                   |
             REST API Request
                   |
                   v
          Python FastAPI Backend
             (agent_backend/)
                   |
                   v
             Agno AI Agent
                   |
                   v
             LLM Provider
                   |
                   v
            AI Response
                   |
                   v
          R Shiny Application
```

### Technology Stack

| Component | Technologies |
|---|---|
| Frontend | R, Shiny |
| Data visualization | ggplot2 |
| Data handling | R |
| API communication | httr2, REST API |
| AI backend | Python, FastAPI |
| AI agent framework | Agno |
| Language model | External LLM API |
| Deployment | Posit Connect Cloud, Render |
| Version control | Git, GitHub |
| R dependency management | renv |

---

## Repository Structure

```text
CRISPR-Screens-Shinyapp-Explorer/
│
├── app.R                    # Main R Shiny application
│
├── data/
│   ├── gene_level_long.csv  # Gene-level screening results
│   └── sgrna_level_long.csv # sgRNA-level screening results
│
├── GSE302623/               # Dataset-related files
│
├── agent_backend/           # Python AI backend
│   ├── server.py            # FastAPI application (if named server.py)
│   └── ...                  # Agent and backend dependencies
│
├── renv/                    # R environment management
├── renv.lock                # R package dependency lockfile
├── manifest.json            # Deployment dependency manifest
├── .Rprofile
└── README.md
```

---

## Run Locally

### 1. Clone the repository

```bash
git clone https://github.com/ShiraliObul/CRISPR-Screens-Shinyapp-Explorer.git

cd CRISPR-Screens-Shinyapp-Explorer
```

### 2. Restore the R environment

Open the project in R or RStudio and restore its package environment:

```r
install.packages("renv")
renv::restore()
```

### 3. Launch the Shiny application

```r
shiny::runApp()
```

The application should open in your browser.

### 4. Start the AI backend

The AI backend is a separate Python service.

```bash
cd agent_backend

python -m venv .venv

source .venv/bin/activate

pip install -r requirements.txt
```

Configure the required LLM provider API key using the environment variable expected by the backend.

Start the FastAPI server using the actual Python entry-point module:

```bash
uvicorn server:app --host 127.0.0.1 --port 8000
```

If the backend entry-point file has a different name, adjust `server:app` accordingly.

For local AI integration, configure the Shiny application to communicate with the local backend URL:

```text
http://127.0.0.1:8000
```

---

## Deployment

The application is deployed as two separate services:

- **R Shiny frontend:** Posit Connect Cloud.
- **Python AI backend:** Render.

The Shiny frontend communicates with the deployed FastAPI service through an HTTPS REST API endpoint.

To deploy the AI functionality independently, the Python backend must be configured with its required dependencies, environment variables, and accessible API endpoint.

---

## Data

This application uses preprocessed gene-level and sgRNA-level results from the GSE302623 in vivo CRISPR screen in mouse KPC tumors.

The application reads the following result files:

- `data/gene_level_long.csv`
- `data/sgrna_level_long.csv`

The application excludes non-targeting control entries and rows with missing log2 fold-change values from its displayed analysis.

For the original study and dataset, see:

- [GEO: GSE302623](https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE302623)

---

## Project Goals

This project demonstrates the integration of computational biology, interactive data visualization, and generative AI into a unified analytical application.

It brings together:

- CRISPR screen result exploration.
- Gene- and sgRNA-level statistical visualization.
- Interactive filtering and data export.
- R and Python interoperability.
- REST API development and backend integration.
- LLM-powered natural-language interaction.
- Cloud deployment of a multi-component application.

The broader goal is to make complex functional genomics datasets more accessible and easier to explore through interactive and AI-assisted analytical tools.

---

## Future Development

Potential extensions include:

- Integration of additional CRISPR screening datasets.
- Cross-screen and cross-condition comparisons.
- Integration with public resources such as DepMap.
- Gene set and pathway enrichment analysis.
- Improved AI grounding using selected screening results and supporting biological evidence.
- More comprehensive candidate-gene prioritization and reporting.

---

## Author

**Shirali Obul, PhD**

Bioinformatics Scientist | Computational Biology | AI-Enabled Biomedical Data Analysis

[GitHub](https://github.com/ShiraliObul)

---

## Disclaimer

This application is intended for research and exploratory data analysis. AI-generated interpretations are not experimentally validated conclusions and should be independently evaluated using the original data, statistical evidence, and relevant scientific literature.