import requests
url = "http://127.0.0.1:8000/infrastructure/k8s"
try:
    print(f"Fetching from {url}...")
    r = requests.get(url)
    print(f"Status: {r.status_code}")
    print(f"Body: {r.json()}")
except Exception as e:
    print(f"Error: {e}")
