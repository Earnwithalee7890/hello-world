@echo off
echo ========================
echo Stacks Contract Deployer
echo ========================
echo.

REM Set your private key (replace with actual key or use environment variable)
SET STACKS_PRIVATE_KEY=%STACKS_PRIVATE_KEY%

if "%STACKS_PRIVATE_KEY%"=="" (
    echo ERROR: Please set STACKS_PRIVATE_KEY environment variable
    echo Example: SET STACKS_PRIVATE_KEY=your_private_key_here
    pause
    exit /b 1
)

echo Installing Stacks CLI...
call npm install -g @stacks/cli 2>nul

echo.
echo Deploying 12 contracts to Stacks Mainnet...
echo.

REM Contract 1
echo [1/12] Deploying time-locked-vesting...
stx deploy ./new-contracts/time-locked-vesting.clar time-locked-vesting -n main -k %STACKS_PRIVATE_KEY%
timeout /t 15 /nobreak >nul

REM Contract 2
echo [2/12] Deploying prediction-market...
stx deploy ./new-contracts/prediction-market.clar prediction-market -n main -k %STACKS_PRIVATE_KEY%
timeout /t 15 /nobreak >nul

REM Contract 3
echo [3/12] Deploying decentralized-job-board...
stx deploy ./new-contracts/decentralized-job-board.clar decentralized-job-board -n main -k %STACKS_PRIVATE_KEY%
timeout /t 15 /nobreak >nul

REM Contract 4
echo [4/12] Deploying builder-insurance...
stx deploy ./new-contracts/builder-insurance.clar builder-insurance -n main -k %STACKS_PRIVATE_KEY%
timeout /t 15 /nobreak >nul

REM Contract 5
echo [5/12] Deploying oracle-price-feed...
stx deploy ./new-contracts/oracle-price-feed.clar oracle-price-feed -n main -k %STACKS_PRIVATE_KEY%
timeout /t 15 /nobreak >nul

REM Contract 6
echo [6/12] Deploying simple-amm...
stx deploy ./new-contracts/simple-amm.clar simple-amm -n main -k %STACKS_PRIVATE_KEY%
timeout /t 15 /nobreak >nul

REM Contract 7
echo [7/12] Deploying subscription-manager...
stx deploy ./new-contracts/subscription-manager.clar subscription-manager -n main -k %STACKS_PRIVATE_KEY%
timeout /t 15 /nobreak >nul

REM Contract 8
echo [8/12] Deploying ip-registry...
stx deploy ./new-contracts/ip-registry.clar ip-registry -n main -k %STACKS_PRIVATE_KEY%
timeout /t 15 /nobreak >nul

REM Contract 9
echo [9/12] Deploying freelance-escrow...
stx deploy ./new-contracts/freelance-escrow.clar freelance-escrow -n main -k %STACKS_PRIVATE_KEY%
timeout /t 15 /nobreak >nul

REM Contract 10
echo [10/12] Deploying quadratic-funding...
stx deploy ./new-contracts/quadratic-funding.clar quadratic-funding -n main -k %STACKS_PRIVATE_KEY%
timeout /t 15 /nobreak >nul

REM Contract 11
echo [11/12] Deploying builder-lottery...
stx deploy ./new-contracts/builder-lottery.clar builder-lottery -n main -k %STACKS_PRIVATE_KEY%
timeout /t 15 /nobreak >nul

REM Contract 12
echo [12/12] Deploying reputation-derivatives...
stx deploy ./new-contracts/reputation-derivatives.clar reputation-derivatives -n main -k %STACKS_PRIVATE_KEY%

echo.
echo ========================
echo All contracts deployed!
echo ========================
pause
