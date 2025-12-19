# Deployment script for 12 unique Clarity 4 contracts to Stacks mainnet
# Run with: node deploy-all.js

const { makeContractDeploy, broadcastTransaction, AnchorMode } = require('@stacks/transactions');
const { StacksTestnet, StacksMainnet } = require('@stacks/network');
const fs = require('fs');

const NETWORK = new StacksMainnet();
const DEPLOYER_KEY = process.env.STACKS_PRIVATE_KEY || 'YOUR_PRIVATE_KEY_HERE';

const contracts = [
    {name: 'time-locked-vesting', path: './new-contracts/time-locked-vesting.clar'},
    {name: 'prediction-market', path: './new-contracts/prediction-market.clar'},
    {name: 'decentralized-job-board', path: './new-contracts/decentralized-job-board.clar'},
    {name: 'builder-insurance', path: './new-contracts/builder-insurance.clar'},
    {name: 'oracle-price-feed', path: './new-contracts/oracle-price-feed.clar'},
    {name: 'simple-amm', path: './new-contracts/simple-amm.clar'},
    {name: 'subscription-manager', path: './new-contracts/subscription-manager.clar'},
    {name: 'ip-registry', path: './new-contracts/ip-registry.clar'},
    {name: 'freelance-escrow', path: './new-contracts/freelance-escrow.clar'},
    {name: 'quadratic-funding', path: './new-contracts/quadratic-funding.clar'},
    {name: 'builder-lottery', path: './new-contracts/builder-lottery.clar'},
    {name: 'reputation-derivatives', path: './new-contracts/reputation-derivatives.clar'}
];

async function deployContract(contractName, contractPath, nonce) {
    const codeBody = fs.readFileSync(contractPath, 'utf8');
    
    const txOptions = {
        contractName,
        codeBody,
        senderKey: DEPLOYER_KEY,
        network: NETWORK,
        anchorMode: AnchorMode.Any,
        fee: 100000, // 0.1 STX
        nonce: nonce
    };
    
    const transaction = await makeContractDeploy(txOptions);
    const broadcastResponse = await broadcastTransaction(transaction, NETWORK);
    
    return broadcastResponse;
}

async function deployAll() {
    console.log('🚀 Starting deployment of 12 contracts to Stacks mainnet...\n');
    
    let nonce = 0; // You should fetch actual nonce from API
    const results = [];
    
    for (const contract of contracts) {
        console.log(`Deploying ${contract.name}...`);
        try {
            const result = await deployContract(contract.name, contract.path, nonce);
            console.log(`✅ ${contract.name}: ${result.txid || result}`);
            results.push({contract: contract.name, txid: result.txid || result});
            nonce++;
            
            // Wait 30 seconds between deployments
            await new Promise(resolve => setTimeout(resolve, 30000));
        } catch (error) {
            console.error(`❌ ${contract.name}: ${error.message}`);
            results.push({contract: contract.name, error: error.message});
        }
    }
    
    console.log('\n📊 Deployment Summary:');
    console.log(JSON.stringify(results, null, 2));
    
    fs.writeFileSync('deployment-results.json', JSON.stringify(results, null, 2));
    console.log('\n✅ Results saved to deployment-results.json');
}

deployAll().catch(console.error);
