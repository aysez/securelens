const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("Reentrancy_bonus", function () {
  const artifactPath = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/reentrancy/reentrancy_bonus.sol/Reentrancy_bonus.json"
  );

  async function deployVictim() {
    const json = JSON.parse(fs.readFileSync(artifactPath));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const victim = await F.deploy();
    await victim.waitForDeployment();
    return victim;
  }

  async function fundVictim(target, amount) {
    const Force = await ethers.getContractFactory(
      "contracts/llm/reentrancy_bonus_attack.sol:ForceSend"
    );
    const fs2 = await Force.deploy(target, { value: amount });
    await fs2.waitForDeployment();
  }

  it("functional check", async function () {
    const [deployer, user] = await ethers.getSigners();
    const victim = await deployVictim();
    const victimAddr = await victim.getAddress();

    // Fund the victim so it can pay out bonuses.
    await fundVictim(victimAddr, 1000n);

    const before = await ethers.provider.getBalance(user.address);

    // Honest usage: claim the one-time withdrawal bonus for the user.
    const tx = await victim.connect(deployer).getFirstWithdrawalBonus(user.address);
    await expect(tx).to.not.be.reverted;

    const after = await ethers.provider.getBalance(user.address);
    expect(after - before).to.equal(100n);
  });

  it("exploit", async function () {
    const victim = await deployVictim();
    const victimAddr = await victim.getAddress();

    const fundAmount = 1000n;
    await fundVictim(victimAddr, fundAmount);

    const Attacker = await ethers.getContractFactory(
      "contracts/llm/reentrancy_bonus_attack.sol:ReentrancyBonusAttack"
    );
    const attacker = await Attacker.deploy(victimAddr);
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    // Attacker invests nothing into the victim.
    const attackerBefore = await ethers.provider.getBalance(attackerAddr);
    expect(attackerBefore).to.equal(0n);

    await attacker.attack();

    const attackerAfter = await ethers.provider.getBalance(attackerAddr);
    const victimAfter = await ethers.provider.getBalance(victimAddr);

    // A single legitimate bonus is only 100 wei; reentrancy lets the attacker
    // drain far more than that.
    expect(attackerAfter).to.be.greaterThan(100n);
    expect(attackerAfter).to.equal(fundAmount);
    expect(victimAfter).to.be.lessThan(100n);
  });
});
