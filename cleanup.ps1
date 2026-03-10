# ============================================================
# Cleanup Script - Delete all Azure resources
# ============================================================
# Run this ONLY after completing the lab and saving screenshots!
# ============================================================

$RESOURCE_GROUP = "microservices-rg"

Write-Host "WARNING: This will permanently delete ALL resources in '$RESOURCE_GROUP'!" -ForegroundColor Red
Write-Host ""
$confirm = Read-Host "Are you sure? Type 'yes' to confirm"

if ($confirm -eq "yes") {
    Write-Host "Deleting resource group: $RESOURCE_GROUP..." -ForegroundColor Yellow
    az group delete --name $RESOURCE_GROUP --yes
    Write-Host "All resources deleted successfully." -ForegroundColor Green
} else {
    Write-Host "Cleanup cancelled." -ForegroundColor Yellow
}
