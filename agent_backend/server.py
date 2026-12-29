
from fastapi import FastAPI
from pydantic import BaseModel
from dotenv import load_dotenv

from agent import crispr_agent

load_dotenv()

app = FastAPI(title="CRISPR AI Backend")


class Question(BaseModel):
    question: str


@app.get("/health")
def health():
    return {"status": "running"}


@app.post("/ask")
def ask_agent(request: Question):

    response = crispr_agent.run(request.question)

    return {
        "answer": str(response.content)
    }

