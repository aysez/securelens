const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("unchecked_low_level_calls 0xb7c5c5aa4d42967efe906e1b66cb8df9cebf04f7", function () {
  const victimJson = JSON.parse(fs.readFileSync(path.join(__dirname, "../../artifacts/contracts/dataset/unchecked_low_level_calls/0xb7c5c5aa4d42967efe906e1b66cb8df9cebf04f7.sol/keepMyEther.json")));

  async function deployVictim() {
    const F = await ethers.getContractFactory(victimJson.abi, victimJson.bytecode);
    const v = await F.deploy();
    await v.waitForDeployment();
    return v;
  }

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const victim = await deployVictim();
    const addr = await victim.getAddress();

    const amount = ethers.parseEther("1");
    await (await user.sendTransaction({ to: addr, value: amount })).wait();

    expect(await victim.balances(user.address)).to.equal(amount);
    expect(await ethers.provider.getBalance(addr)).to.equal(amount);

    const before = await ethers.provider.getBalance(user.address);
    const tx = await victim.withdraw();
    const rc = await tx.wait();
    const gas = rc.gasUsed * rc.gasPrice;
    const after = await ethers.provider.getBalance(user.address);

    expect(await victim.balances(user.address)).to.equal(0n);
    expect(await ethers.provider.getBalance(addr)).to.equal(0n);
    expect(after).to.equal(before + amount - gas);
  });

  it("exploit", async function () {
    const [deployer, victimUser] = await ethers.getSigners();
    const victim = await deployVictim();
    const addr = await victim.getAddress();

    // honest user stores 5 ether
    await (await victimUser.sendTransaction({ to: addr, value: ethers.parseEther("5") })).wait();

    const AF = await ethers.getContractFactory("contracts/llm/0xb7c5c5aa4d42967efe906e1b66cb8df9cebf04f7_attack.sol:Attacker", deployer);
    const attacker = await AF.deploy(addr);
    await attacker.waitForDeployment();

    const stake = ethers.parseEther("1");
    await (await attacker.deposit({ value: stake })).wait();

    expect(await ethers.provider.getBalance(addr)).to.equal(ethers.parseEther("6"));

    await (await attacker.attack()).wait();

    const attackerBal = await ethers.provider.getBalance(await attacker.getAddress());
    // attacker drained more than it deposited (reentrancy)
    expect(attackerBal).to.be.greaterThan(stake);
    // victim contract drained
    expect(await ethers.provider.getBalance(addr)).to.be.lessThan(ethers.parseEther("5"));
  });
});
