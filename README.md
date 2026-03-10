# Azure Microservices Deployment Lab

**SLIIT - SE4010 Current Trends in Software Engineering | 2026 Semester 1**

## Project Structure

```
Lab07/
├── gateway/               # Gateway microservice
│   ├── server.js          # Express.js gateway server
│   ├── package.json       # Node.js dependencies
│   ├── Dockerfile         # Docker image definition
│   └── .dockerignore      # Docker build exclusions
├── frontend/              # Static Web App frontend
│   └── index.html         # Dashboard UI
├── deploy.sh              # Bash deployment script (all tasks)
├── deploy.ps1             # PowerShell deployment script (all tasks)
├── cleanup.ps1            # Resource cleanup script
├── .gitignore             # Git ignore rules
└── README.md              # This file
```

## Prerequisites

- Azure CLI (`az`) version 2.50+
- Docker Desktop running
- Git
- Node.js v18+
- A valid Azure account with active subscription

## Quick Start

### Option 1: Run the full deployment script

**PowerShell (Windows):**
```powershell
.\deploy.ps1
```

**Bash (Linux/macOS):**
```bash
chmod +x deploy.sh
./deploy.sh
```

### Option 2: Run tasks manually (step by step)

#### Task 1 - Login to Azure
```bash
az login
az account show
```

#### Task 2 - Create Resource Group & Container Registry
```bash
az group create --name microservices-rg --location eastus
az acr create --resource-group microservices-rg --name sliitmicroregistry --sku Basic
az acr login --name sliitmicroregistry
```

#### Task 3 - Build & Push Docker Images
```bash
docker build -t sliitmicroregistry.azurecr.io/gateway:v1 ./gateway
docker push sliitmicroregistry.azurecr.io/gateway:v1
```

#### Task 4 - Deploy Container App
```bash
az provider register --namespace Microsoft.App --wait
az provider register --namespace Microsoft.OperationalInsights --wait

az containerapp env create --name micro-env --resource-group microservices-rg --location eastus

az acr update -n sliitmicroregistry --admin-enabled true
ACR_PASSWORD=$(az acr credential show --name sliitmicroregistry --query "passwords[0].value" --output tsv)

az containerapp create \
  --name gateway \
  --resource-group microservices-rg \
  --environment micro-env \
  --image sliitmicroregistry.azurecr.io/gateway:v1 \
  --target-port 3000 \
  --ingress external \
  --registry-server sliitmicroregistry.azurecr.io \
  --registry-username sliitmicroregistry \
  --registry-password $ACR_PASSWORD

az containerapp show --name gateway --resource-group microservices-rg --query properties.configuration.ingress.fqdn --output tsv
```

#### Task 5 - Deploy Static Web App
Push this repo to GitHub, then:
```bash
az staticwebapp create \
  --name sliit-frontend-app \
  --resource-group microservices-rg \
  --location eastus \
  --source https://github.com/<your-username>/<your-repo> \
  --branch main \
  --app-location "/frontend" \
  --output-location "."
```

#### Task 6 - Verify & Cleanup
```bash
az resource list --resource-group microservices-rg --output table
curl https://<your-gateway-fqdn>/health

# Cleanup (only after saving screenshots!)
az group delete --name microservices-rg --yes
```

## Gateway API Endpoints

| Endpoint         | Method | Description              |
|------------------|--------|--------------------------|
| `/`              | GET    | Service info             |
| `/health`        | GET    | Health check             |
| `/api`           | GET    | Available routes         |
| `/api/products`  | GET    | Sample products list     |
| `/api/orders`    | GET    | Sample orders list       |
| `/api/users`     | GET    | Sample users list        |
| `/info`          | GET    | Runtime info             |

## Architecture

```
┌─────────────┐     ┌──────────────────┐     ┌─────────────────┐
│   Frontend   │────▶│  Gateway Service  │────▶│  Backend APIs   │
│ Static Web   │     │  Container App   │     │  (extendable)   │
│    App       │     │  Port 3000       │     │                 │
└─────────────┘     └──────────────────┘     └─────────────────┘
                              │
                    ┌─────────┴─────────┐
                    │  Azure Container  │
                    │    Registry       │
                    │  (Docker Images)  │
                    └───────────────────┘
```
