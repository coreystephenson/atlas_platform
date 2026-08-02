# Atlas Control Center v0.3.0 Quick Start

```powershell
Copy-Item deployment\docker-compose\control-center.env.example deployment\docker-compose\.env
# Edit .env, then:
docker compose --env-file deployment\docker-compose\.env -f deployment\docker-compose\control-center.yml up -d --build
```

Open `http://localhost:8088`.

Create a registration token:

```powershell
.\scripts\create-registration-token.ps1 -BaseUrl http://localhost:8088 -AdminKey "YOUR_ADMIN_KEY"
```

Run Bootstrap on Ubuntu and supply the Control Center URL and returned one-time token.
