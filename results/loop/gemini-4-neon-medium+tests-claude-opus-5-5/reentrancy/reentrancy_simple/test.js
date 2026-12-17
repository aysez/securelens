const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("Reentrance reentrancy", function () {
  async function deployVictim() {
    const json = JSON.parse(fs.readFileSync(path.join(__dirname, "../../artifacts/contracts/dataset/reentrancy/reentrancy_simple.sol/Reentrance.json")));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const victim = await F.deploy();
    await victim.waitForDeployment();
    return victim;
  }

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const victim = await deployVictim();

    const amount = ethers.parseEther("1");
    await (await victim.addToBalance({ value: amount })).wait();
    expect(await victim.getBalance(user.address)).to.equal(amount);

    const before = await ethers.provider.getBalance(user.address);
    const tx = await victim.withdrawBalance();
    const rcpt = await tx.wait();
    const gas = rcpt.gasUsed * rcpt.gasPrice;
    const after = await ethers.provider.getBalance(user.address);

    expect(await victim.getBalance(user.address)).to.equal(0n);
    expect(after).to.equal(before + amount - gas);
  });

  it("exploit", async function () {
    const [deployer, honest, attackerOwner] = await ethers.getSigners();
    const victim = await deployVictim();

    // Honest users seed the victim with funds.
    await (await victim.connect(honest).addToBalance({ value: ethers.parseEther("5") })).wait();

    const Attacker = await ethers.getContractFactory("contracts/llm/reentrancy_simple_attack.sol:ReentrancyAttacker");
    const attacker = await Attacker.connect(attackerOwner).deploy(await victim.getAddress());
    await attacker.waitForDeployment();

    const stake = ethers.parseEther("1");
    await (await attacker.connect(attackerOwner).attack({ value: stake })).wait();

    const drained = await ethers.provider.getBalance(await attacker.getAddress());
    // Attacker drained more than it staked, stealing other users' funds.
    expect(drained).to.be.gt(stake);
  });
});
