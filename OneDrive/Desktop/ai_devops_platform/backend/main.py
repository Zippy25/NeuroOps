from fastapi import FastAPI, BackgroundTasks, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from pydantic import BaseModel
from typing import Optional, List
import json
import os
# package-safe config import
try:
    from backend.config import config
except Exception:
    from config import config
import sys
# Ensure repo root and backend dir are on sys.path so imports work when uvicorn runs
repo_root = os.path.dirname(os.path.dirname(__file__))
backend_dir = os.path.dirname(__file__)
if repo_root not in sys.path:
    sys.path.insert(0, repo_root)
if backend_dir not in sys.path:
    sys.path.insert(0, backend_dir)

# -------------------------------
# Internal Services (robust imports using importlib)
# Attempts to import from `backend.<module>` first, then falls back to top-level module name.
# -------------------------------
import importlib

def _load(module_name):
    try:
        return importlib.import_module(f"backend.{module_name}")
    except Exception:
        return importlib.import_module(module_name)

_mod = _load('llm_predictor'); predict_build_from_idea = getattr(_mod, 'predict_build_from_idea')
_mod = _load('executor'); execute_code = getattr(_mod, 'execute_code')
_mod = _load('pipeline_manager'); execute_pipeline = getattr(_mod, 'execute_pipeline'); PIPELINE_STATE = getattr(_mod, 'PIPELINE_STATE'); get_saved_repos = getattr(_mod, 'get_saved_repos')
_mod = _load('metrics_store'); get_metrics_data = getattr(_mod, 'get_metrics_data')
_mod = _load('persistence'); create_user = getattr(_mod, 'create_user'); verify_user = getattr(_mod, 'verify_user'); save_repository = getattr(_mod, 'save_repository')
_mod = _load('persistence'); save_prediction = getattr(_mod, 'save_prediction'); get_prediction_history = getattr(_mod, 'get_prediction_history')
_mod = _load('explainability'); explain_rl_decision = getattr(_mod, 'explain_rl_decision'); explain_llm_prediction = getattr(_mod, 'explain_llm_prediction')
_mod = _load('github_builder'); build_from_github = getattr(_mod, 'build_from_github')
_mod = _load('github_service'); clone_repo = getattr(_mod, 'clone_repo'); get_main_content = getattr(_mod, 'get_main_content')
_mod = _load('agent_service'); agent = getattr(_mod, 'agent')
_mod = _load('security_scanner'); run_security_scan = getattr(_mod, 'run_security_scan'); scan_single_file = getattr(_mod, 'scan_single_file')
_mod = _load('settings_manager'); load_settings = getattr(_mod, 'load_settings'); save_settings = getattr(_mod, 'save_settings')
_mod = _load('real_infrastructure'); get_real_infrastructure_data = getattr(_mod, 'get_real_infrastructure_data'); get_service_mesh_map = getattr(_mod, 'get_service_mesh_map')
_mod = _load('email_service'); send_test_email = getattr(_mod, 'send_test_email')
_mod = _load('artifact_manager'); get_artifacts = getattr(_mod, 'get_artifacts')

# -------------------------------
# App Initialization
# -------------------------------
app = FastAPI(
    title="AI-Driven DevOps Platform Backend",
    version="1.0.0"
)

app.add_middleware(
    CORSMiddleware,
    # Allow any localhost port (Flutter web often uses random ports)
    allow_origin_regex=r"http://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# -------------------------------
# Request Models
# -------------------------------
class IdeaPredictionRequest(BaseModel):
    idea: str
    language: str
    framework: str
    cicd: str

class CodeExecutionRequest(BaseModel):
    code: str
    language: str = "python"

class PipelineRequest(BaseModel):
    repo_url: str
    branch: Optional[str] = "main"
    email: Optional[str] = None

class AuthRequest(BaseModel):
    username: str
    password: str

class SyncRequest(BaseModel):
    url: str
    action: str

# -------------------------------
# Endpoints
# -------------------------------

@app.get("/")
def health_check():
    return {"status": "running", "service": "AI DevOps Platform Backend"}

@app.get("/infrastructure/nodes")
def get_infra_nodes():
    return get_real_infrastructure_data()

@app.get("/infrastructure/mesh")
def get_mesh():
    return get_service_mesh_map()

@app.get("/infrastructure/k8s")
def get_k8s_status():
    import subprocess
    import logging
    import os
    import json
    try:
        # Check kubectl
        try:
            subprocess.run("kubectl version --client", shell=True, check=True, capture_output=True, timeout=5)
        except subprocess.TimeoutExpired:
            return {"status": "INACTIVE", "context": "kubectl command timed out", "provider": "Timeout", "nodes": "0/0", "pods": "0", "nodes_list": [], "pods_list": []}
        except FileNotFoundError:
            return {"status": "INACTIVE", "context": "kubectl not installed. Install kubectl to enable Kubernetes monitoring.", "provider": "Not Installed", "nodes": "0/0", "pods": "0", "nodes_list": [], "pods_list": []}
        except:
            return {"status": "INACTIVE", "context": "kubectl not found or not configured", "provider": "Missing Tool", "nodes": "0/0", "pods": "0", "nodes_list": [], "pods_list": []}

        # Get context
        try:
            context = subprocess.check_output("kubectl config current-context", shell=True, stderr=subprocess.STDOUT, timeout=5).decode().strip()
        except subprocess.TimeoutExpired:
            return {"status": "INACTIVE", "context": "Kubectl context check timed out", "provider": "Timeout", "nodes": "0/0", "pods": "0", "nodes_list": [], "pods_list": []}
        except subprocess.CalledProcessError:
            return {"status": "INACTIVE", "context": "No Kubernetes cluster configured. Run 'kubectl config' to set up a cluster.", "provider": "Not Configured", "nodes": "0/0", "pods": "0", "nodes_list": [], "pods_list": []}
        except:
            context = "Unknown"

        try:
            # Fetch Nodes Detail
            nodes_json = subprocess.check_output("kubectl get nodes -o json", shell=True, stderr=subprocess.STDOUT, timeout=10).decode()
            try:
                nodes_data = json.loads(nodes_json)
            except json.JSONDecodeError:
                return {"status": "INACTIVE", "context": f"Invalid response from cluster '{context}'", "provider": "Parse Error", "nodes": "0/0", "pods": "0", "nodes_list": [], "pods_list": []}
            
            nodes_list = []
            for item in nodes_data.get('items', []):
                status_list = [c.get('type') for c in item.get('status', {}).get('conditions', []) if c.get('status') == 'True']
                nodes_list.append({
                    "name": item.get('metadata', {}).get('name'),
                    "status": "Ready" if "Ready" in status_list else "NotReady",
                    "version": item.get('status', {}).get('nodeInfo', {}).get('kubeletVersion'),
                    "os": item.get('status', {}).get('nodeInfo', {}).get('osImage')
                })

            # Fetch Pods Detail
            pods_json = subprocess.check_output("kubectl get pods -A -o json", shell=True, stderr=subprocess.STDOUT, timeout=10).decode()
            try:
                pods_data = json.loads(pods_json)
            except json.JSONDecodeError:
                pods_data = {"items": []}
                
            pods_list = []
            for item in pods_data.get('items', []):
                pods_list.append({
                    "name": item.get('metadata', {}).get('name'),
                    "namespace": item.get('metadata', {}).get('namespace'),
                    "status": item.get('status', {}).get('phase'),
                    "ip": item.get('status', {}).get('podIP')
                })

            return {
                "status": "ACTIVE", 
                "context": context, 
                "provider": "Local K8s",
                "nodes": f"{len(nodes_list)}/{len(nodes_list)}",
                "pods": str(len(pods_list)),
                "nodes_list": nodes_list,
                "pods_list": pods_list
            }
        except subprocess.TimeoutExpired:
            return {
                "status": "INACTIVE", 
                "context": f"Cluster '{context}' not responding (timeout)", 
                "provider": "Timeout",
                "nodes": "0/0",
                "pods": "0",
                "nodes_list": [],
                "pods_list": []
            }
        except subprocess.CalledProcessError as e:
            err_msg = e.output.decode() if e.output else str(e)
            # Provide more specific error messages
            if "connection refused" in err_msg.lower():
                msg = f"Cannot connect to cluster '{context}'. Is the cluster running?"
            elif "not found" in err_msg.lower():
                msg = f"Cluster '{context}' not found. Check your kubeconfig."
            else:
                msg = f"Cluster '{context}' error: {err_msg[:80]}"
            return {
                "status": "INACTIVE", 
                "context": msg, 
                "provider": "Offline",
                "nodes": "0/0",
                "pods": "0",
                "nodes_list": [],
                "pods_list": []
            }
    except Exception as e:
        logging.error(f"K8s Error: {str(e)}")
        return {"status": "INACTIVE", "context": str(e), "provider": "Error", "nodes": "0/0", "pods": "0", "nodes_list": [], "pods_list": []}

@app.get("/scan-security")
def api_scan_security():
    """Triggers the security scanner on the local project directory."""
    project_path = os.path.dirname(os.path.dirname(__file__))
    return run_security_scan(project_path)

@app.get("/artifacts")
def api_get_artifacts():
    """Returns a list of build artifacts and binaries."""
    project_path = os.path.dirname(os.path.dirname(__file__))
    return get_artifacts(project_path)

@app.get("/artifacts/download/{name}")
def api_download_artifact(name: str):
    """Downloads a specific artifact file."""
    project_path = os.path.dirname(os.path.dirname(__file__))
    file_path = os.path.join(project_path, "artifacts", name)
    if os.path.exists(file_path):
        return FileResponse(file_path, filename=name)
    raise HTTPException(status_code=404, detail="Artifact not found")

@app.get("/artifacts/scan/{name}")
def api_scan_artifact(name: str):
    """Scans a specific artifact for vulnerabilities."""
    project_path = os.path.dirname(os.path.dirname(__file__))
    file_path = os.path.join(project_path, "artifacts", name)
    return scan_single_file(file_path)

@app.get("/settings")
def api_get_settings():
    """Retrieves current global settings."""
    return load_settings()

@app.post("/settings")
def api_update_settings(settings: dict):
    """Updates global settings."""
    return save_settings(settings)

def predict_build_idea(req: IdeaPredictionRequest):
    result = predict_build_from_idea(idea=req.idea, language=req.language, framework=req.framework, cicd=req.cicd)
    # Persist prediction history (best-effort)
    try:
        import json as _json
        save_prediction(req.idea, req.language, req.framework, req.cicd, _json.dumps(result), int(result.get('success_probability', 0)), str(result.get('risk_level', 'Unknown')))
    except Exception:
        pass
    return result


@app.get('/predictions')
def list_predictions(limit: int = 50):
    try:
        return get_prediction_history(limit)
    except Exception as e:
        return {'status': 'error', 'message': str(e)}

@app.post("/execute-code")
def execute_user_code(req: CodeExecutionRequest):
    return execute_code(code=req.code, language=req.language)

# --- Auth Endpoints ---

@app.post("/auth/register")
def register(req: AuthRequest):
    success = create_user(req.username, req.password)
    if success:
        return {"status": "success", "message": "User registered successfully."}
    return {"status": "error", "message": "Username already exists."}

@app.post("/auth/login")
def login(req: AuthRequest):
    user = verify_user(req.username, req.password)
    if user:
        return {"status": "success", "message": f"Welcome, {req.username}", "user": dict(user)}
    return {"status": "error", "message": "Invalid credentials."}

# --- Pipeline & Repo Endpoints ---

@app.get("/saved-repos")
def list_saved_repos():
    return get_saved_repos()

@app.post("/sync-repo")
def sync_repository(req: SyncRequest):
    try:
        # Clone repo
        path = clone_repo(req.url)
        repo_name = path.split("\\")[-1] # Simple windows path split
        if "/" in repo_name: repo_name = repo_name.split("/")[-1]
        
        # Persist to DB
        save_repository(req.url, "main", "IDLE") # Default main branch
        
        # Get content for editor
        content, filename = get_main_content(path)
        
        return {
            "status": "success",
            "message": f"Successfully synced {repo_name}",
            "log": f"Cloned {req.url} to {path}",
            "content": content
        }
    except Exception as e:
        return {"status": "error", "message": str(e)}

@app.post("/start-pipeline")
def api_start_pipeline(req: PipelineRequest, background_tasks: BackgroundTasks):
    # Reset global state for new run
    PIPELINE_STATE["status"] = "RUNNING"
    PIPELINE_STATE["logs"] = []
    PIPELINE_STATE["steps"] = []
    PIPELINE_STATE["suggested_fix"] = None
    PIPELINE_STATE["error_details"] = None
    
    background_tasks.add_task(execute_pipeline, req.repo_url, req.branch, req.email)
    return {"status": "success", "message": f"Pipeline started for {req.repo_url}."}

@app.post("/test-email")
def api_test_email(req: dict):
    email = req.get("email")
    if not email:
        return {"status": "error", "message": "Email address is required."}
    
    success, message = send_test_email(email)
    if success:
        return {"status": "success", "message": message}
    else:
        return {"status": "error", "message": message}

@app.get("/pipeline-status")
def get_pipeline_status():
    return PIPELINE_STATE

@app.post("/pipeline/action")
def pipeline_action(req: dict, background_tasks: BackgroundTasks):
    action = req.get("action") # APPROVE, OVERRIDE
    
    if PIPELINE_STATE["status"] != "AWAITING_OVERRIDE":
        return {"status": "error", "message": "Pipeline is not in an override state"}

    if action == "APPROVE":
        # Operator approves to resume pipeline (assumes fixes applied externally or via apply-fix endpoint)
        PIPELINE_STATE["status"] = "RUNNING"
        PIPELINE_STATE["logs"].append("🔨 Operator approved resuming pipeline.")
        return {"status": "success", "message": "Pipeline resumed by operator."}
    
    elif action == "OVERRIDE":
        PIPELINE_STATE["status"] = "FAILED"
        PIPELINE_STATE["logs"].append("🚫 MANUAL OVERRIDE: Operator rejected AI repair.")
        return {"status": "success", "message": "Manual override successful. Pipeline halted."}


@app.post('/pipeline/apply-fix')
def pipeline_apply_fix(req: dict):
    """Apply a fix to a file identified in PIPELINE_STATE['error_files'].

    Expected body: { 'repo_url': '<url>', 'file': '<filename>', 'content': '<new file content>' }
    """
    repo_url = req.get('repo_url')
    file = req.get('file')
    content = req.get('content')
    if not repo_url or not file or content is None:
        return {"status": "error", "message": "Missing repo_url, file or content"}
    try:
        backend_dir = os.path.dirname(__file__)
        repo_name = repo_url.split('/')[-1]
        target = os.path.join(backend_dir, 'repos', repo_name, file)
        if not os.path.exists(os.path.dirname(target)):
            return {"status": "error", "message": "Repo or file path does not exist"}
        with open(target, 'w', encoding='utf-8') as fh:
            fh.write(content)
        # Mark pipeline to resume
        PIPELINE_STATE['logs'].append(f"🛠️ Operator applied fix to {file}")
        PIPELINE_STATE['status'] = 'RUNNING'
        return {"status": "success", "message": f"Applied fix to {file}. Pipeline resuming."}
    except Exception as e:
        return {"status": "error", "message": str(e)}

def finish_healed_pipeline():
    import time
    time.sleep(2)
    PIPELINE_STATE["status"] = "COMPLETED"
    PIPELINE_STATE["logs"].append("🎉 Pipeline completed successfully after manual governance approval.")

@app.get("/metrics")
def get_metrics():
    return get_metrics_data(get_saved_repos(), PIPELINE_STATE)


@app.get('/repo/{repo_name}/builds')
def list_repo_builds(repo_name: str):
    """List build manifests and artifacts for a given repo (from filesystem)."""
    backend_dir = os.path.dirname(__file__)
    repo_dir = os.path.join(backend_dir, 'repos', repo_name)
    builds_dir = os.path.join(repo_dir, 'builds')
    if not os.path.exists(builds_dir):
        return []
    items = []
    for f in sorted(os.listdir(builds_dir), reverse=True):
        if f.startswith('manifest_') and f.endswith('.json'):
            try:
                with open(os.path.join(builds_dir, f), 'r', encoding='utf-8') as fh:
                    m = json.load(fh)
                    items.append(m)
            except:
                continue
    return items


@app.get('/repo/{repo_name}/builds/{artifact_name}')
def get_build_artifact(repo_name: str, artifact_name: str):
    backend_dir = os.path.dirname(__file__)
    path = os.path.join(backend_dir, 'repos', repo_name, 'builds', artifact_name)
    if not os.path.exists(path):
        return {"status": "error", "message": "not found"}
    try:
        with open(path, 'r', encoding='utf-8') as fh:
            return {"status": "success", "content": fh.read()}
    except Exception as e:
        return {"status": "error", "message": str(e)}


@app.get('/repo/{repo_name}/file')
def get_repo_file(repo_name: str, path: str):
    """Return the contents of a source file inside backend/repos/<repo_name>.

    Query parameter: path (filename relative to repo root)
    """
    backend_dir = os.path.dirname(__file__)
    target = os.path.join(backend_dir, 'repos', repo_name, path)
    if not os.path.exists(target):
        return {"status": "error", "message": "not found"}
    try:
        with open(target, 'r', encoding='utf-8') as fh:
            return {"status": "success", "content": fh.read()}
    except Exception as e:
        return {"status": "error", "message": str(e)}


@app.post("/chatbot")
def chatbot(req: dict, background_tasks: BackgroundTasks):
    """Simple chatbot bridge to the Ignis agent.

    Expects JSON body: {"query": "..."}
    The agent may schedule background tasks (e.g., start pipeline) using FastAPI BackgroundTasks.
    """
    query = req.get("query") if isinstance(req, dict) else None
    if not query:
        return {"status": "error", "message": "Missing 'query' in request body."}

    try:
        result = agent.process_command(query, background_tasks=background_tasks)
        return result
    except Exception as e:
        return {"status": "error", "message": str(e)}


class WriteFileRequest(BaseModel):
    filename: str
    content: str


@app.post("/workspace/write-file")
def write_workspace_file(req: WriteFileRequest):
    """Write a file into the backend workspace repos folder so the frontend workspace can open it.

    Saves under backend/repos/workspace/<filename>
    """
    try:
        base = __file__
        backend_dir = os.path.dirname(__file__)
        workspace_dir = os.path.join(backend_dir, "repos", "workspace")
        os.makedirs(workspace_dir, exist_ok=True)
        safe_name = os.path.basename(req.filename)
        target = os.path.join(workspace_dir, safe_name)
        with open(target, "w", encoding="utf-8") as f:
            f.write(req.content)
        return {"status": "success", "message": f"Wrote {safe_name} to workspace", "path": target}
    except Exception as e:
        return {"status": "error", "message": str(e)}


class CreateRepoRequest(BaseModel):
    repo_url: str
    files: List[dict]


@app.post('/workspace/create-repo')
def create_repo(req: CreateRepoRequest):
    try:
        backend_dir = os.path.dirname(__file__)
        repo_name = req.repo_url.split('/')[-1]
        repo_dir = os.path.join(backend_dir, 'repos', repo_name)
        os.makedirs(repo_dir, exist_ok=True)
        # write files
        for f in req.files:
            fname = os.path.basename(f.get('filename', 'file.txt'))
            content = f.get('content', '')
            target = os.path.join(repo_dir, fname)
            with open(target, 'w', encoding='utf-8') as fh:
                fh.write(content)

        # persist in DB
        save_repository(req.repo_url, 'main', 'IDLE')

        return {"status": "success", "message": f"Created repo {repo_name}", "path": repo_dir}
    except Exception as e:
        return {"status": "error", "message": str(e)}
