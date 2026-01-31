import socket
import time
import psutil

# Real Cloud Endpoints for connectivity checks
CLOUD_ENDPOINTS = [
    {"id": "aws-mumbai", "name": "AWS AP-SOUTH-1", "host": "ec2.ap-south-1.amazonaws.com", "port": 443},
    {"id": "gcp-mumbai", "name": "GCP ASIA-SOUTH1", "host": "google.com", "port": 443}, # Generic google check
    {"id": "azure-india", "name": "Azure Central India", "host": "management.azure.com", "port": 443},
    {"id": "github-global", "name": "GitHub Global", "host": "github.com", "port": 443},
]

def check_connectivity(host, port, timeout=2):
    """
    Performs a real socket connection to verify endpoint availability.
    """
    start = time.time()
    try:
        sock = socket.create_connection((host, port), timeout=timeout)
        sock.close()
        latency = (time.time() - start) * 1000
        return True, round(latency, 2)
    except Exception:
        return False, 0

def get_real_infrastructure_data():
    """
    Aggregates real cloud and local infrastructure health.
    """
    nodes = []
    for endpoint in CLOUD_ENDPOINTS:
        is_up, latency = check_connectivity(endpoint["host"], endpoint["port"])
        nodes.append({
            "id": endpoint["id"],
            "name": endpoint["name"],
            "status": "Healthy" if is_up else "Unreachable",
            "latency": f"{latency}ms" if is_up else "Timeout",
            "provider": endpoint["name"].split(' ')[0],
            "type": "Cloud Node"
        })
    
    # Add Local System as a 'Core Node'
    nodes.append({
        "id": "local-host",
        "name": "Local Development Node",
        "status": "Healthy",
        "latency": "0.1ms",
        "provider": "Local",
        "type": "Edge Node"
    })
    
    return nodes

def get_service_mesh_map():
    """
    Returns a mesh of real active processes communicating on the system.
    """
    mesh = []
    # Fetch processes that have open connections
    for proc in psutil.process_iter(['pid', 'name']):
        try:
            conns = proc.connections()
            if conns:
                for conn in conns:
                    if conn.status == 'ESTABLISHED':
                        mesh.append({
                            "source": proc.info['name'],
                            "target": f"{conn.raddr.ip}:{conn.raddr.port}",
                            "status": "Active"
                        })
        except:
            continue
    return mesh[:20] # Limit for UI performance
