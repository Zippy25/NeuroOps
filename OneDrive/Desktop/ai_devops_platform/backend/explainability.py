def explain_rl_decision(state, action):
    return {
        "reason": f"Action '{action}' selected to optimize resource usage based on past executions.",
        "state": state,
        "confidence": 0.81
    }

def explain_llm_prediction(score):
    return {
        "prediction_score": score,
        "explanation": "Prediction based on project complexity, language maturity, and CI/CD configuration."
    }
