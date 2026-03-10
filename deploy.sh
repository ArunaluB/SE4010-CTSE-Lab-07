#!/bin/bash
# ============================================================
# SLIIT SE4010 - Azure Microservices Deployment Lab
# Full Deployment Script - All Tasks (1–6)
# ============================================================
# USAGE:
#   chmod +x deploy.sh
#   ./deploy.sh
#
# PREREQUISITES:
#   - Azure CLI (az) v2.50+
#   - Docker Desktop running
#   - Git installed
#   - Node.js v18+
#
# IMPORTANT: Replace these variables with your own values before running!
# ============================================================

# ---- CONFIGURATION ----
RESOURCE_GROUP="microservices-rg"
LOCATION="eastus"
ACR_NAME="sliitmicroregistry"          # Must be globally unique! Append your student ID if taken
CONTAINER_ENV="micro-env"
CONTAINER_APP="gateway"
STATIC_WEB_APP="sliit-frontend-app"
IMAGE_TAG="v1"
TARGET_PORT=3000

# Uncomment and set if using a GitHub repo for the frontend:
# GITHUB_REPO="https://github.com/<your-username>/<your-repo>"
# GITHUB_BRANCH="main"

echo "============================================"
echo "  SLIIT Azure Microservices Deployment Lab"
echo "============================================"
echo ""

# =============================================
# TASK 1 – Login to Azure
# =============================================
echo ">>> TASK 1: Login to Azure"
echo "-------------------------------------------"

echo "Checking Azure CLI version..."
az --version | head -1

echo ""
echo "Logging in to Azure..."
az login

echo ""
echo "Verifying account..."
az account show --output table

echo ""
echo "✅ Task 1 Complete - Logged in to Azure"
echo ""

# =============================================
# TASK 2 – Create Resource Group & Container Registry
# =============================================
echo ">>> TASK 2: Create Resource Group & Container Registry"
echo "-------------------------------------------"

echo "Creating resource group: $RESOURCE_GROUP in $LOCATION..."
az group create --name $RESOURCE_GROUP --location $LOCATION

echo ""
echo "Creating container registry: $ACR_NAME..."
az acr create \
  --resource-group $RESOURCE_GROUP \
  --name $ACR_NAME \
  --sku Basic

echo ""
echo "Logging Docker into ACR..."
az acr login --name $ACR_NAME

echo ""
echo "✅ Task 2 Complete - Resource Group & ACR created"
echo ""

# =============================================
# TASK 3 – Build & Push Docker Images
# =============================================
echo ">>> TASK 3: Build & Push Docker Images"
echo "-------------------------------------------"

echo "Building gateway Docker image..."
docker build -t ${ACR_NAME}.azurecr.io/gateway:${IMAGE_TAG} ./gateway

echo ""
echo "Verifying local image..."
docker images | grep gateway

echo ""
echo "Pushing image to ACR..."
docker push ${ACR_NAME}.azurecr.io/gateway:${IMAGE_TAG}

echo ""
echo "Verifying image in ACR..."
az acr repository list --name $ACR_NAME --output table
az acr repository show-tags --name $ACR_NAME --repository gateway --output table

echo ""
echo "✅ Task 3 Complete - Docker image built and pushed"
echo ""

# =============================================
# TASK 4 – Deploy Container App
# =============================================
echo ">>> TASK 4: Deploy Container App"
echo "-------------------------------------------"

echo "Registering Microsoft.App provider..."
az provider register --namespace Microsoft.App --wait

echo ""
echo "Registering Microsoft.OperationalInsights provider..."
az provider register --namespace Microsoft.OperationalInsights --wait

echo ""
echo "Creating Container Apps environment: $CONTAINER_ENV..."
az containerapp env create \
  --name $CONTAINER_ENV \
  --resource-group $RESOURCE_GROUP \
  --location $LOCATION

echo ""
echo "Enabling ACR admin credentials..."
az acr update -n $ACR_NAME --admin-enabled true

echo ""
echo "Getting ACR credentials..."
ACR_PASSWORD=$(az acr credential show --name $ACR_NAME --query "passwords[0].value" --output tsv)
ACR_USERNAME=$(az acr credential show --name $ACR_NAME --query "username" --output tsv)

echo "ACR Username: $ACR_USERNAME"

echo ""
echo "Deploying container app: $CONTAINER_APP..."
az containerapp create \
  --name $CONTAINER_APP \
  --resource-group $RESOURCE_GROUP \
  --environment $CONTAINER_ENV \
  --image ${ACR_NAME}.azurecr.io/gateway:${IMAGE_TAG} \
  --target-port $TARGET_PORT \
  --ingress external \
  --registry-server ${ACR_NAME}.azurecr.io \
  --registry-username $ACR_USERNAME \
  --registry-password $ACR_PASSWORD

echo ""
echo "Getting gateway URL..."
GATEWAY_FQDN=$(az containerapp show \
  --name $CONTAINER_APP \
  --resource-group $RESOURCE_GROUP \
  --query properties.configuration.ingress.fqdn \
  --output tsv)

echo ""
echo "🌐 Gateway URL: https://$GATEWAY_FQDN"
echo ""
echo "✅ Task 4 Complete - Container App deployed"
echo ""

# =============================================
# TASK 5 – Deploy Static Web App Frontend
# =============================================
echo ">>> TASK 5: Deploy Static Web App Frontend"
echo "-------------------------------------------"
echo ""
echo "⚠️  Static Web App deployment requires a GitHub repository."
echo "    Please run the following commands manually after pushing"
echo "    the frontend folder to your GitHub repo:"
echo ""
echo "    az staticwebapp create \\"
echo "      --name $STATIC_WEB_APP \\"
echo "      --resource-group $RESOURCE_GROUP \\"
echo "      --location $LOCATION \\"
echo "      --source https://github.com/<your-username>/<your-repo> \\"
echo "      --branch main \\"
echo "      --app-location \"/frontend\" \\"
echo "      --output-location \".\""
echo ""
echo "    After deploying, set the gateway URL:"
echo "    az staticwebapp appsettings set \\"
echo "      --name $STATIC_WEB_APP \\"
echo "      --resource-group $RESOURCE_GROUP \\"
echo "      --setting-names REACT_APP_API_URL=https://$GATEWAY_FQDN"
echo ""
echo "✅ Task 5 instructions displayed"
echo ""

# =============================================
# TASK 6 – Verify Deployment
# =============================================
echo ">>> TASK 6: Verify Deployment"
echo "-------------------------------------------"

echo "Listing all resources in $RESOURCE_GROUP..."
az resource list --resource-group $RESOURCE_GROUP --output table

echo ""
echo "Testing gateway health endpoint..."
if [ -n "$GATEWAY_FQDN" ]; then
    curl -s https://$GATEWAY_FQDN/health
    echo ""
fi

echo ""
echo "Checking container app logs..."
az containerapp logs show \
  --name $CONTAINER_APP \
  --resource-group $RESOURCE_GROUP \
  --follow false 2>/dev/null || echo "(Logs may take a moment to be available)"

echo ""
echo "============================================"
echo "  🎉 DEPLOYMENT COMPLETE!"
echo "============================================"
echo ""
echo "  Gateway URL: https://$GATEWAY_FQDN"
echo ""
echo "  To clean up all resources when done:"
echo "  az group delete --name $RESOURCE_GROUP --yes"
echo ""
echo "============================================"
