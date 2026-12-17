const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("DEP_BANK reentrancy", function () {
  const artBase = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/reentrancy/0xaae1f51cf3339f18b6d3f3bdc75a5facd744b0b8.sol"
  );

  function loadFactoryFromFile(name) {
    const json = JSON.parse(fs.readFileSync(path.join(artBase, name + ".json")));
    return ethers.getContractFactory(json.abi, json.bytecode);
  }

  async function deployBank() {
    const Log = await loadFactoryFromFile("LogFile");
    const log = await Log.deploy();
    await log.waitForDeployment();

    const Bank = await loadFactoryFromFile("DEP_BANK");
    const bank = await Bank.deploy();
    await bank.waitForDeployment();

    await (await bank.SetLogFile(await log.getAddress())).wait();
    return { bank, log };
  }

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const { bank } = await deployBank();

    const amount = ethers.parseEther("1");
    await (await bank.Deposit({ value: amount })).wait();

    expect(await bank.balances(user.address)).to.equal(amount);

    const bankAddr = await bank.getAddress();
    const before = await ethers.provider.getBalance(bankAddr);
    expect(before).to.equal(amount);

    await (await bank.Collect(amount)).wait();

    expect(await bank.balances(user.address)).to.equal(0n);
    expect(await ethers.provider.getBalance(bankAddr)).to.equal(0n);
  });

  it("exploit", async function () {
    const [deployer, victim, attackerEOA] = await ethers.getSigners();
    const { bank } = await deployBank();
    const bankAddr = await bank.getAddress();

    // Victim deposits funds into the bank.
    await (await bank.connect(victim).Deposit({ value: ethers.parseEther("5") })).wait();

    const Attacker = await ethers.getContractFactory(
      "contracts/llm/0xaae1f51cf3339f18b6d3f3bdc75a5facd744b0b8_attack.sol:Attacker"
    );
    const attacker = await Attacker.connect(attackerEOA).deploy(bankAddr);
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    const invest = ethers.parseEther("1");
    await (await attacker.connect(attackerEOA).attack({ value: invest })).wait();

    const drained = await ethers.provider.getBalance(attackerAddr);
    // Attacker drained more than it invested thanks to reentrancy.
    expect(drained).to.be.gt(invest);
  });
});
