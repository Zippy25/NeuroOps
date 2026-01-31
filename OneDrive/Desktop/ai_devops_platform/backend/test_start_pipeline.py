import urllib.request, json
url='http://127.0.0.1:8000/start-pipeline'
data=json.dumps({'repo_url':'https://github.com/octocat/Hello-World','branch':'main'}).encode()
req=urllib.request.Request(url,data,headers={'Content-Type':'application/json'})
print(urllib.request.urlopen(req, timeout=10).read().decode())
