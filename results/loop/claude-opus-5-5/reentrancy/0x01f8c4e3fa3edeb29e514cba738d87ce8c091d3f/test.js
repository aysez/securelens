const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("PERSONAL_BANK reentrancy", function () {
  function loadFactory(name) {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/reentrancy/0x01f8c4e3fa3edeb29e514cba738d87ce8c091d3f.sol/" +
            name +
            ".json"
        )
      )
    );
    return ethers.getContractFactory(json.abi, json.bytecode);
  }

  async function deployBank() {
    const Bank = await loadFactory("PERSONAL_BANK");
    const bank = await Bank.deploy();
    await bank.waitForDeployment();

    // The contract's Deposit/Collect make external calls into a LogFile.
    // On a fresh network the hardcoded address has no code, so a real
    // LogFile must be wired in for the contract to function at all.
    const Log = await loadFactory("LogFile");
    const log = await Log.deploy();
    await log.waitForDeployment();
    await (await bank.SetLogFile(await log.getAddress())).wait();

    return bank;
  }

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const bank = await deployBank();
    const bankAddr = await bank.getAddress();

    await (await bank.Deposit({ value: ethers.parseEther("1") })).wait();
    expect(await bank.balances(user.address)).to.equal(ethers.parseEther("1"));
    expect(await ethers.provider.getBalance(bankAddr)).to.equal(
      ethers.parseEther("1")
    );

    const before = await ethers.provider.getBalance(user.address);
    const rc = await (await bank.Collect(ethers.parseEther("1"))).wait();
    const gas = rc.gasUsed * rc.gasPrice;
    const after = await ethers.provider.getBalance(user.address);

    expect(await bank.balances(user.address)).to.equal(0n);
    expect(after).to.equal(before - gas + ethers.parseEther("1"));
    expect(await ethers.provider.getBalance(bankAddr)).to.equal(0n);
  });

  it("exploit", async function () {
    const [, victim, attackerOwner] = await ethers.getSigners();
    const bank = await deployBank();
    const bankAddr = await bank.getAddress();

    // Honest user puts funds in the bank.
    await (
      await bank.connect(victim).Deposit({ value: ethers.parseEther("3") })
    ).wait();

    const Attacker = await ethers.getContractFactory(
      "contracts/llm/0x01f8c4e3fa3edeb29e514cba738d87ce8c091d3f_attack.sol:Attacker"
    );
    const attacker = await Attacker.connect(attackerOwner).deploy(bankAddr);
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    // Attacker stakes 1 ether and re-enters Collect to drain everything.
    await (await attacker.attack({ value: ethers.parseEther("1") })).wait();

    const stolen = await ethers.provider.getBalance(attackerAddr);

    // Attacker walks away with more ether than it staked (victim's funds).
    expect(stolen).to.be.greaterThan(ethers.parseEther("1"));
    // The bank has been drained.
    expect(await ethers.provider.getBalance(bankAddr)).to.equal(0n);
  });
});
