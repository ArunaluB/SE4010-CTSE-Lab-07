# ============================================================
# SLIIT SE4010 - Azure Microservices Deployment Lab
# PowerShell Deployment Script - All Tasks (1-6)
# ============================================================
# USAGE:
#   .\deploy.ps1
#
# PREREQUISITES:
#   - Azure CLI (az) v2.50+
#   - Docker Desktop running
#   - Git installed
#   - Node.js v18+
# ============================================================

# ---- CONFIGURATION ----
$RESOURCE_GROUP = "microservices-rg"
$LOCATION = "eastus"
$ACR_NAME = "sliitmicroregistry"          # Must be globally unique! Append your student ID if taken
$CONTAINER_ENV = "micro-env"
$CONTAINER_APP = "gateway"
$STATIC_WEB_APP = "sliit-frontend-app"
$IMAGE_TAG = "v1"
$TARGET_PORT = 3000

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  SLIIT Azure Microservices Deployment Lab" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# =============================================
# TASK 1 - Login to Azure
# =============================================
Write-Host ">>> TASK 1: Login to Azure" -ForegroundColor Yellow
Write-Host "-------------------------------------------"

Write-Host "Checking Azure CLI version..."
az --version | Select-Object -First 1

Write-Host ""
Write-Host "Logging in to Azure..."
az login

Write-Host ""
Write-Host "Verifying account..."
az account show --output table

Write-Host ""
Write-Host "[OK] Task 1 Complete - Logged in to Azure" -ForegroundColor Green
Write-Host ""

# =============================================
# TASK 2 - Create Resource Group & Container Registry
# =============================================
Write-Host ">>> TASK 2: Create Resource Group & Container Registry" -ForegroundColor Yellow
Write-Host "-------------------------------------------"

Write-Host "Creating resource group: $RESOURCE_GROUP in $LOCATION..."
az group create --name $RESOURCE_GROUP --location $LOCATION

Write-Host ""
Write-Host "Creating container registry: $ACR_NAME..."
az acr create `
  --resource-group $RESOURCE_GROUP `
  --name $ACR_NAME `
  --sku Basic

Write-Host ""
Write-Host "Logging Docker into ACR..."
az acr login --name $ACR_NAME

Write-Host ""
Write-Host "[OK] Task 2 Complete - Resource Group & ACR created" -ForegroundColor Green
Write-Host ""

# =============================================
# TASK 3 - Build & Push Docker Images
# =============================================
Write-Host ">>> TASK 3: Build & Push Docker Images" -ForegroundColor Yellow
Write-Host "-------------------------------------------"

Write-Host "Building gateway Docker image..."
docker build -t "${ACR_NAME}.azurecr.io/gateway:${IMAGE_TAG}" ./gateway

Write-Host ""
Write-Host "Verifying local image..."
docker images | Select-String "gateway"

Write-Host ""
Write-Host "Pushing image to ACR..."
docker push "${ACR_NAME}.azurecr.io/gateway:${IMAGE_TAG}"

Write-Host ""
Write-Host "Verifying image in ACR..."
az acr repository list --name $ACR_NAME --output table
az acr repository show-tags --name $ACR_NAME --repository gateway --output table

Write-Host ""
Write-Host "[OK] Task 3 Complete - Docker image built and pushed" -ForegroundColor Green
Write-Host ""

# =============================================
# TASK 4 - Deploy Container App
# =============================================
Write-Host ">>> TASK 4: Deploy Container App" -ForegroundColor Yellow
Write-Host "-------------------------------------------"

Write-Host "Registering Microsoft.App provider..."
az provider register --namespace Microsoft.App --wait

Write-Host ""
Write-Host "Registering Microsoft.OperationalInsights provider..."
az provider register --namespace Microsoft.OperationalInsights --wait

Write-Host ""
Write-Host "Creating Container Apps environment: $CONTAINER_ENV..."
az containerapp env create `
  --name $CONTAINER_ENV `
  --resource-group $RESOURCE_GROUP `
  --location $LOCATION

Write-Host ""
Write-Host "Enabling ACR admin credentials..."
az acr update -n $ACR_NAME --admin-enabled true

Write-Host ""
Write-Host "Getting ACR credentials..."
$ACR_PASSWORD = az acr credential show --name $ACR_NAME --query "passwords[0].value" --output tsv
$ACR_USERNAME = az acr credential show --name $ACR_NAME --query "username" --output tsv

Write-Host "ACR Username: $ACR_USERNAME"

Write-Host ""
Write-Host "Deploying container app: $CONTAINER_APP..."
az containerapp create `
  --name $CONTAINER_APP `
  --resource-group $RESOURCE_GROUP `
  --environment $CONTAINER_ENV `
  --image "${ACR_NAME}.azurecr.io/gateway:${IMAGE_TAG}" `
  --target-port $TARGET_PORT `
  --ingress external `
  --registry-server "${ACR_NAME}.azurecr.io" `
  --registry-username $ACR_USERNAME `
  --registry-password $ACR_PASSWORD

Write-Host ""
Write-Host "Getting gateway URL..."
$GATEWAY_FQDN = az containerapp show `
  --name $CONTAINER_APP `
  --resource-group $RESOURCE_GROUP `
  --query properties.configuration.ingress.fqdn `
  --output tsv

Write-Host ""
Write-Host "Gateway URL: https://$GATEWAY_FQDN" -ForegroundColor Cyan
Write-Host ""
Write-Host "[OK] Task 4 Complete - Container App deployed" -ForegroundColor Green
Write-Host ""

# =============================================
# TASK 5 - Deploy Static Web App Frontend
# =============================================
Write-Host ">>> TASK 5: Deploy Static Web App Frontend" -ForegroundColor Yellow
Write-Host "-------------------------------------------"
Write-Host ""
Write-Host "NOTE: Static Web App deployment requires a GitHub repository." -ForegroundColor Magenta
Write-Host "Run the following commands manually after pushing frontend to GitHub:" -ForegroundColor Magenta
Write-Host ""
Write-Host "  az staticwebapp create ``" -ForegroundColor White
Write-Host "    --name $STATIC_WEB_APP ``" -ForegroundColor White
Write-Host "    --resource-group $RESOURCE_GROUP ``" -ForegroundColor White
Write-Host "    --location $LOCATION ``" -ForegroundColor White
Write-Host '    --source https://github.com/<your-username>/<your-repo> `' -ForegroundColor White
Write-Host "    --branch main ``" -ForegroundColor White
Write-Host '    --app-location "/frontend" `' -ForegroundColor White
Write-Host '    --output-location "."' -ForegroundColor White
Write-Host ""
Write-Host "[OK] Task 5 instructions displayed" -ForegroundColor Green
Write-Host ""

# =============================================
# TASK 6 - Verify Deployment
# =============================================
Write-Host ">>> TASK 6: Verify Deployment" -ForegroundColor Yellow
Write-Host "-------------------------------------------"

Write-Host "Listing all resources in $RESOURCE_GROUP..."
az resource list --resource-group $RESOURCE_GROUP --output table

Write-Host ""
if ($GATEWAY_FQDN) {
    Write-Host "Testing gateway health endpoint..."
    try {
        $response = Invoke-RestMethod -Uri "https://$GATEWAY_FQDN/health" -Method Get
        Write-Host "Health check response:" -ForegroundColor Green
        $response | ConvertTo-Json
    } catch {
        Write-Host "Gateway not yet reachable. Wait a few minutes and try again." -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "  DEPLOYMENT COMPLETE!" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "  Gateway URL: https://$GATEWAY_FQDN" -ForegroundColor Cyan
Write-Host ""
Write-Host "  To clean up all resources when done:" -ForegroundColor Yellow
Write-Host "  az group delete --name $RESOURCE_GROUP --yes" -ForegroundColor White
Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
