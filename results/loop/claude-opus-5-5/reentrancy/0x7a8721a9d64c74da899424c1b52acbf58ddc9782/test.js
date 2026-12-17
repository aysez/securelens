const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("PrivateDeposit reentrancy", function () {
  const victimPath = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/reentrancy/0x7a8721a9d64c74da899424c1b52acbf58ddc9782.sol/PrivateDeposit.json"
  );

  async function deployVictim() {
    const json = JSON.parse(fs.readFileSync(victimPath));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const victim = await F.deploy();
    await victim.waitForDeployment();
    return victim;
  }

  it("functional check", async function () {
    const [owner, user] = await ethers.getSigners();
    const victim = await deployVictim();

    const depositAmount = ethers.parseEther("1");

    await (await victim.connect(user).Deposit({ value: depositAmount })).wait();
    expect(await victim.balances(user.address)).to.equal(depositAmount);

    const before = await ethers.provider.getBalance(user.address);
    const tx = await victim.connect(user).CashOut(depositAmount);
    const rcpt = await tx.wait();
    const gas = rcpt.gasUsed * rcpt.gasPrice;
    const after = await ethers.provider.getBalance(user.address);

    expect(await victim.balances(user.address)).to.equal(0n);
    expect(after).to.equal(before + depositAmount - gas);
  });

  it("exploit", async function () {
    const [owner, user, attackerOwner] = await ethers.getSigners();
    const victim = await deployVictim();

    // Honest user funds the victim
    await (await victim.connect(user).Deposit({ value: ethers.parseEther("5") })).wait();

    const attackerJson = await ethers.getContractFactory(
      "contracts/llm/0x7a8721a9d64c74da899424c1b52acbf58ddc9782_attack.sol:Attacker"
    );
    const attacker = await attackerJson
      .connect(attackerOwner)
      .deploy(await victim.getAddress());
    await attacker.waitForDeployment();

    const stake = ethers.parseEther("1");
    await (await attacker.connect(attackerOwner).attack({ value: stake })).wait();

    const drained = await ethers.provider.getBalance(await attacker.getAddress());
    expect(drained).to.be.greaterThan(stake);

    const victimBal = await ethers.provider.getBalance(await victim.getAddress());
    expect(victimBal).to.be.lessThan(ethers.parseEther("5"));
  });
});
