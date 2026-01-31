import sqlite3
import os
import datetime
import hashlib
from typing import List, Dict, Optional

# Detect environment and choose database
IS_PRODUCTION = os.getenv("RAILWAY_ENVIRONMENT") is not None
DATABASE_URL = os.getenv("DATABASE_URL")

if IS_PRODUCTION and DATABASE_URL:
    # Use PostgreSQL in production
    import psycopg2
    from psycopg2.extras import RealDictCursor
    USE_POSTGRES = True
    # Railway provides postgres:// but psycopg2 needs postgresql://
    if DATABASE_URL.startswith("postgres://"):
        DATABASE_URL = DATABASE_URL.replace("postgres://", "postgresql://", 1)
else:
    # Use SQLite locally
    USE_POSTGRES = False
    DB_PATH = os.path.join(os.path.dirname(__file__), "devops_platform.db")

def get_db_connection():
    if USE_POSTGRES:
        conn = psycopg2.connect(DATABASE_URL)
        return conn
    else:
        conn = sqlite3.connect(DB_PATH)
        conn.row_factory = sqlite3.Row
        return conn

def init_db():
    conn = get_db_connection()
    cursor = conn.cursor()
    
    # Users table
    cursor.execute('''
    CREATE TABLE IF NOT EXISTS users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT UNIQUE NOT NULL,
        password_hash TEXT NOT NULL,
        role TEXT DEFAULT 'operator',
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )
    ''')
    
    # Repositories table
    cursor.execute('''
    CREATE TABLE IF NOT EXISTS repositories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        url TEXT UNIQUE NOT NULL,
        branch TEXT NOT NULL,
        status TEXT DEFAULT 'IDLE',
        owner_id INTEGER,
        FOREIGN KEY (owner_id) REFERENCES users (id)
    )
    ''')
    
    # Builds table
    cursor.execute('''
    CREATE TABLE IF NOT EXISTS builds (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        repo_id INTEGER,
        status TEXT NOT NULL,
        logs TEXT,
        success BOOLEAN,
        duration REAL,
        timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (repo_id) REFERENCES repositories (id)
    )
    ''')

    # Predictions table
    cursor.execute('''
    CREATE TABLE IF NOT EXISTS predictions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        idea TEXT,
        language TEXT,
        framework TEXT,
        cicd TEXT,
        result_json TEXT,
        success_probability INTEGER,
        risk_level TEXT,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )
    ''')
    
    conn.commit()
    conn.close()

# --- Auth Helpers ---

def hash_password(password: str) -> str:
    return hashlib.sha256(password.encode()).hexdigest()

def create_user(username, password, role='operator'):
    conn = get_db_connection()
    try:
        conn.execute('INSERT INTO users (username, password_hash, role) VALUES (?, ?, ?)',
                     (username, hash_password(password), role))
        conn.commit()
        return True
    except sqlite3.IntegrityError:
        return False
    finally:
        conn.close()

def verify_user(username, password):
    conn = get_db_connection()
    user = conn.execute('SELECT * FROM users WHERE username = ? AND password_hash = ?',
                        (username, hash_password(password))).fetchone()
    conn.close()
    return user

# --- Repository Helpers ---

def save_repository(url, branch, status='IDLE'):
    conn = get_db_connection()
    try:
        conn.execute('''
            INSERT INTO repositories (url, branch, status) 
            VALUES (?, ?, ?)
            ON CONFLICT(url) DO UPDATE SET branch=excluded.branch, status=excluded.status
        ''', (url, branch, status))
        conn.commit()
    finally:
        conn.close()

def get_repositories() -> List[Dict]:
    conn = get_db_connection()
    repos = conn.execute('SELECT * FROM repositories').fetchall()
    conn.close()
    return [dict(r) for r in repos]

def update_repo_status(url, status):
    conn = get_db_connection()
    conn.execute('UPDATE repositories SET status = ? WHERE url = ?', (status, url))
    conn.commit()
    conn.close()

# --- Build Helpers ---

def add_build_record(success: bool, repo_url: str, status: str, logs: str = "", duration: float = 0.0):
    conn = get_db_connection()
    # Find repo_id
    repo = conn.execute('SELECT id FROM repositories WHERE url = ?', (repo_url,)).fetchone()
    if not repo:
        save_repository(repo_url, "main", status)
        repo = conn.execute('SELECT id FROM repositories WHERE url = ?', (repo_url,)).fetchone()
    
    repo_id = repo['id']
    conn.execute('''
        INSERT INTO builds (repo_id, status, logs, success, duration)
        VALUES (?, ?, ?, ?, ?)
    ''', (repo_id, status, logs, success, duration))
    conn.commit()
    conn.close()

def get_build_history(limit=50) -> List[Dict]:
    conn = get_db_connection()
    builds = conn.execute('''
        SELECT b.*, r.url as repo_url FROM builds b
        JOIN repositories r ON b.repo_id = r.id
        ORDER BY b.timestamp DESC LIMIT ?
    ''', (limit,)).fetchall()
    conn.close()
    return [dict(b) for b in builds]


def save_prediction(idea: str, language: str, framework: str, cicd: str, result_json: str, success_probability: int, risk_level: str):
    conn = get_db_connection()
    try:
        conn.execute('''
            INSERT INTO predictions (idea, language, framework, cicd, result_json, success_probability, risk_level)
            VALUES (?, ?, ?, ?, ?, ?, ?)
        ''', (idea, language, framework, cicd, result_json, success_probability, risk_level))
        conn.commit()
    finally:
        conn.close()


def get_prediction_history(limit=50) -> List[Dict]:
    conn = get_db_connection()
    rows = conn.execute('''
        SELECT id, idea, language, framework, cicd, result_json, success_probability, risk_level, created_at
        FROM predictions
        ORDER BY created_at DESC LIMIT ?
    ''', (limit,)).fetchall()
    conn.close()
    return [dict(r) for r in rows]

# Initialize on import
init_db()
