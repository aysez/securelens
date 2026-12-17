const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("Reentrance reentrancy", function () {
  async function deployVictim() {
    const json = JSON.parse(fs.readFileSync(path.join(__dirname, "../../artifacts/contracts/dataset/reentrancy/reentrance.sol/Reentrance.json")));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const victim = await F.deploy();
    await victim.waitForDeployment();
    return victim;
  }

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const victim = await deployVictim();

    const amount = ethers.parseEther("1");
    await (await victim.donate(user.address, { value: amount })).wait();
    expect(await victim.balanceOf(user.address)).to.equal(amount);

    const before = await ethers.provider.getBalance(user.address);
    const tx = await victim.withdraw(amount);
    const rc = await tx.wait();
    const gas = rc.gasUsed * rc.gasPrice;
    const after = await ethers.provider.getBalance(user.address);

    expect(await victim.balanceOf(user.address)).to.equal(0n);
    expect(after).to.equal(before + amount - gas);
  });

  it("exploit", async function () {
    const [deployer, honest] = await ethers.getSigners();
    const victim = await deployVictim();

    // Honest user funds the contract
    await (await victim.donate(honest.address, { value: ethers.parseEther("5") })).wait();

    const AttF = await ethers.getContractFactory("contracts/llm/reentrance_attack.sol:ReentranceAttack");
    const att = await AttF.deploy(await victim.getAddress());
    await att.waitForDeployment();

    const invest = ethers.parseEther("1");
    await (await att.attack({ value: invest })).wait();
    await (await att.collect()).wait();

    const attBalInVictim = await ethers.provider.getBalance(await att.getAddress());
    // collect moved funds to deployer; check victim drained and attacker netted profit
    const victimBal = await ethers.provider.getBalance(await victim.getAddress());

    // The attacker drained more than it invested
    expect(victimBal).to.be.lessThan(ethers.parseEther("5"));
    expect(attBalInVictim).to.equal(0n);

    // Verify total extracted by re-running accounting: attacker took invest + stolen
    // victim should be essentially emptied
    expect(victimBal).to.equal(0n);
  });
});
