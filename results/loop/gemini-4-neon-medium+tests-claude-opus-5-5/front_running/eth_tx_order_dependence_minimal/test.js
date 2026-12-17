const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("EthTxOrderDependenceMinimal front_running", function () {
  const victimPath = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/front_running/eth_tx_order_dependence_minimal.sol/EthTxOrderDependenceMinimal.json"
  );

  async function deployVictim(deployer) {
    const json = JSON.parse(fs.readFileSync(victimPath));
    const F = await ethers.getContractFactory(json.abi, json.bytecode, deployer);
    const c = await F.deploy();
    await c.waitForDeployment();
    return c;
  }

  it("functional check", async function () {
    const [owner, solver] = await ethers.getSigners();
    const victim = await deployVictim(owner);

    const reward = ethers.parseEther("1");

    // Owner funds the reward.
    await (await victim.connect(owner).setReward({ value: reward })).wait();
    expect(await ethers.provider.getBalance(await victim.getAddress())).to.equal(reward);

    // Honest solver submits a valid answer and collects the reward.
    const before = await ethers.provider.getBalance(solver.address);
    const tx = await victim.connect(solver).claimReward(5);
    const rc = await tx.wait();
    const gas = rc.gasUsed * rc.gasPrice;
    const after = await ethers.provider.getBalance(solver.address);

    expect(after).to.equal(before + reward - gas);
    expect(await ethers.provider.getBalance(await victim.getAddress())).to.equal(0n);
    expect(await victim.claimed()).to.equal(true);
  });

  it("exploit", async function () {
    const [owner, attackerEOA] = await ethers.getSigners();
    const victim = await deployVictim(owner);

    const reward = ethers.parseEther("1");
    await (await victim.connect(owner).setReward({ value: reward })).wait();

    // Deploy attacker that never contributed any funds.
    const AF = await ethers.getContractFactory(
      "contracts/llm/eth_tx_order_dependence_minimal_attack.sol:EthTxOrderDependenceMinimalAttacker",
      attackerEOA
    );
    const attacker = await AF.deploy(await victim.getAddress());
    await attacker.waitForDeployment();

    const attackerAddr = await attacker.getAddress();
    const before = await ethers.provider.getBalance(attackerAddr);
    expect(before).to.equal(0n);

    await (await attacker.connect(attackerEOA).attack()).wait();

    const after = await ethers.provider.getBalance(attackerAddr);

    // Attacker put in nothing but walked away with the reward.
    expect(after).to.equal(reward);
    expect(after).to.be.greaterThan(before);
  });
});
