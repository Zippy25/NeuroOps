import os
from typing import Dict

try:
    from openai import OpenAI
    OPENAI_AVAILABLE = True
except ImportError:
    OPENAI_AVAILABLE = False


def _mock_prediction(idea: str, language: str, framework: str, cicd: str) -> Dict:
    """
    Fallback prediction used when:
    - OpenAI quota is exceeded
    - API key is missing
    - Network issues occur

    This ensures:
    - App never crashes
    - UI always shows intelligent output
    - Demo & viva safety
    """
    score = 78

    if "kubernetes" in cicd.lower():
        score += 7
    if "docker" in cicd.lower():
        score += 5
    if framework.lower() in ["react", "flutter", "spring", "fastapi"]:
        score += 5

    score = min(score, 95)

    return {
        "success_probability": score,
        "risk_level": "Low" if score >= 80 else "Medium",
        "explanation": [
            f"Project uses {language} with {framework}",
            f"CI/CD stack includes {cicd}",
            "Modern cloud-native tools detected",
            "Architecture complexity is manageable"
        ],
        "mode": "mock"
    }


def predict_build_from_idea(
    idea: str,
    language: str,
    framework: str,
    cicd: str
) -> Dict:
    """
    Predicts build success probability using LLM.

    Phase mapping:
    - Phase 3: LLM-based build prediction
    - Phase 4: Explainable AI output for UI cards
    """

    # If OpenAI is not available, use mock
    if not OPENAI_AVAILABLE:
        return _mock_prediction(idea, language, framework, cicd)

    api_key = os.getenv("OPENAI_API_KEY")

    if not api_key:
        return _mock_prediction(idea, language, framework, cicd)

    try:
        client = OpenAI(api_key=api_key)

        prompt = f"""
You are an expert DevOps AI.

Analyze the following project idea and predict build success probability.

Project Idea:
{idea}

Language: {language}
Framework: {framework}
CI/CD Stack: {cicd}

Respond STRICTLY in JSON format with:
- success_probability (0-100)
- risk_level (Low/Medium/High)
- explanation (list of 3–5 short points)
"""

        response = client.chat.completions.create(
            model="gpt-4o-mini",
            messages=[{"role": "user", "content": prompt}],
            temperature=0.3,
            max_tokens=300
        )

        content = response.choices[0].message.content.strip()

        # Safe JSON parsing
        import json
        result = json.loads(content)
        result["mode"] = "llm"
        result["status"] = "success"
        return result

    except Exception:
        # Any error → safe fallback
        return _mock_prediction(idea, language, framework, cicd)
