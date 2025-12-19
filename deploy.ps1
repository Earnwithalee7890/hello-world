# PowerShell Deployment Script for Stacks Mainnet
# Deploy 12 contracts using Clarinet or stx-cli

Write-Host "🚀 Deploying 12 Clarity 4 Contracts to Stacks Mainnet" -ForegroundColor Cyan
Write-Host ""

$contracts = @(
    "time-locked-vesting",
    "prediction-market",
    "decentralized-job-board",
    "builder-insurance",
    "oracle-price-feed",
    "simple-amm",
    "subscription-manager",
    "ip-registry",
    "freelance-escrow",
    "quadratic-funding",
    "builder-lottery",
    "reputation-derivatives"
)

$results = @()

foreach ($contract in $contracts) {
    Write-Host "📝 Deploying: $contract" -ForegroundColor Yellow
    
    # Using stacks-cli (install with: npm install -g @stacks/cli)
    # stx deploy_contract ./new-contracts/$contract.clar $contract --network mainnet
    
    # Or using Clarinet
    # clarinet deployments generate --manifest deployments/default.mainnet-plan.yaml
    
    Write-Host "⏳ Contract: $contract queued for deployment" -ForegroundColor Green
    Write-Host "   Path: ./new-contracts/$contract.clar" -ForegroundColor Gray
    Write-Host ""
    
    $results += [PSCustomObject]@{
        Contract = $contract
        Path = "./new-contracts/$contract.clar"
        Status = "Ready"
    }
}

Write-Host ""
Write-Host "📊 Deployment Queue:" -ForegroundColor Cyan
$results | Format-Table -Auto

Write-Host ""
Write-Host "💡 Next Steps:" -ForegroundColor Yellow
Write-Host "1. Ensure you have STX in your deployment wallet"
Write-Host "2. Set your STACKS_PRIVATE_KEY environment variable"
Write-Host "3. Run deployment via Hiro Platform, stacks-cli, or Clarinet"
Write-Host ""
Write-Host "Example using stacks-cli:" -ForegroundColor Green
Write-Host "npm install -g @stacks/cli" -ForegroundColor Gray
Write-Host "stx deploy_contract ./new-contracts/time-locked-vesting.clar time-locked-vesting --network mainnet" -ForegroundColor Gray
