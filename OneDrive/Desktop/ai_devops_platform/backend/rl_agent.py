import random

ACTIONS = ["LOW_CPU", "MEDIUM_CPU", "HIGH_CPU"]

Q_TABLE = {}

def get_state_key(state: dict):
    return tuple(state.values())

def choose_action(state: dict):
    key = get_state_key(state)
    if key not in Q_TABLE:
        Q_TABLE[key] = {a: 0 for a in ACTIONS}

    if random.random() < 0.2:  # exploration
        return random.choice(ACTIONS)
    return max(Q_TABLE[key], key=Q_TABLE[key].get)

def update_q(state, action, reward):
    key = get_state_key(state)
    Q_TABLE[key][action] += 0.1 * reward
