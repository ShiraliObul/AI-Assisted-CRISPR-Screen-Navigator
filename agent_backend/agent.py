
from pathlib import Path
import json
import pandas as pd

from dotenv import load_dotenv
from agno.agent import Agent
from agno.models.google import Gemini

# Load API key from agent_backend/.env
load_dotenv(Path(__file__).resolve().parent / ".env")

# Locate the project root, regardless of the terminal's working directory
PROJECT_DIR = Path(__file__).resolve().parent.parent

DATA_DIR = PROJECT_DIR / "GSE302623"

GENE_FILE = DATA_DIR / "gene_level_long.csv"
SGRNA_FILE = DATA_DIR / "sgrna_level_long.csv"


def get_available_contrasts():
    """Return the available CRISPR screening contrasts."""

    if not GENE_FILE.exists():
        return {"error": f"Gene data file not found: {GENE_FILE}"}

    df = pd.read_csv(GENE_FILE)

    return {
        "contrasts": sorted(df["contrast"].dropna().unique().tolist())
    }


def get_top_enriched_genes(
    contrast: str = "",
    top_n: int = 10,
    fdr_cutoff: float = 0.05
):
    """
    Retrieve the strongest enriched genes from the gene-level
    CRISPR screening results.

    Enriched genes have positive log2 fold change.
    Significant hits have FDR below the specified cutoff.

    If contrast is empty, analyze all available contrasts.
    """

    if not GENE_FILE.exists():
        return {"error": f"Gene data file not found: {GENE_FILE}"}

    df = pd.read_csv(GENE_FILE)

    required = {"gene", "contrast", "lfc", "fdr"}

    if not required.issubset(df.columns):
        return {
            "error": "Missing required columns",
            "available_columns": df.columns.tolist()
        }

    df["lfc"] = pd.to_numeric(df["lfc"], errors="coerce")
    df["fdr"] = pd.to_numeric(df["fdr"], errors="coerce")

    df = df.dropna(subset=["gene", "contrast", "lfc", "fdr"])

    if contrast:
        df = df[df["contrast"] == contrast]

        if df.empty:
            return {
                "error": f"No results found for contrast: {contrast}",
                "available_contrasts": get_available_contrasts()
            }

    # Enriched genes have positive LFC
    enriched = df[df["lfc"] > 0].copy()

    if enriched.empty:
        return {"message": "No enriched genes found."}

    # Separate statistically significant hits
    significant = enriched[enriched["fdr"] < fdr_cutoff]

    results = {}

    groups = (
        enriched.groupby("contrast")
        if not contrast
        else [(contrast, enriched)]
    )

    for contrast_name, group in groups:

        sig_group = group[group["fdr"] < fdr_cutoff]

        # Prefer significant hits. If none exist, show strongest
        # positive LFC candidates without calling them significant.
        if not sig_group.empty:
            selected = sig_group.sort_values(
                ["fdr", "lfc"],
                ascending=[True, False]
            ).head(top_n)

            status = "Statistically significant hits"
        else:
            selected = group.sort_values(
                "lfc",
                ascending=False
            ).head(top_n)

            status = "Top positive LFC candidates; none meet FDR cutoff"

        results[contrast_name] = {
            "status": status,
            "fdr_cutoff": fdr_cutoff,
            "genes": selected[
                ["gene", "lfc", "fdr"]
            ].to_dict(orient="records")
        }

    return json.dumps(results, indent=2)


# Agno AI agent
crispr_agent = Agent(
    name="CRISPR Research Assistant",

    model=Gemini(
        id="gemini-3.5-flash-lite"
    ),

    tools=[
        get_available_contrasts,
        get_top_enriched_genes
    ],

    instructions=[
        "You are a bioinformatics scientist specializing in CRISPR screens.",
        "Use the provided tools to retrieve actual CRISPR screening results.",
        "When asked about enriched genes, call get_top_enriched_genes.",
        "If no contrast is specified, retrieve results across all contrasts.",
        "Enriched genes have positive log2 fold change.",
        "Never invent gene names, fold changes, or FDR values.",
        "Clearly distinguish statistically significant hits from candidates.",
        "Explain the biological interpretation cautiously.",
        "Report the contrast associated with each result."
    ],

    markdown=True
)
