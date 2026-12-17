const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("ETH_VAULT reentrancy", function () {
  const base = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/reentrancy/0x8c7777c45481dba411450c228cb692ac3d550344.sol"
  );

  async function deployVault() {
    const logJson = JSON.parse(fs.readFileSync(path.join(base, "Log.json")));
    const LogF = await ethers.getContractFactory(logJson.abi, logJson.bytecode);
    const log = await LogF.deploy();
    await log.waitForDeployment();

    const vaultJson = JSON.parse(fs.readFileSync(path.join(base, "ETH_VAULT.json")));
    const VaultF = await ethers.getContractFactory(vaultJson.abi, vaultJson.bytecode);
    const vault = await VaultF.deploy(await log.getAddress());
    await vault.waitForDeployment();
    return vault;
  }

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const vault = await deployVault();
    const vaultAddr = await vault.getAddress();

    const dep = ethers.parseEther("2");
    await (await vault.connect(user).Deposit({ value: dep })).wait();

    expect(await vault.balances(user.address)).to.equal(dep);
    expect(await ethers.provider.getBalance(vaultAddr)).to.equal(dep);

    await (await vault.connect(user).CashOut(dep)).wait();

    expect(await vault.balances(user.address)).to.equal(0n);
    expect(await ethers.provider.getBalance(vaultAddr)).to.equal(0n);
  });

  it("exploit", async function () {
    const [owner, honest, attackerEOA] = await ethers.getSigners();
    const vault = await deployVault();
    const vaultAddr = await vault.getAddress();

    // Honest user funds the vault.
    await (await vault.connect(honest).Deposit({ value: ethers.parseEther("5") })).wait();

    const AttackerF = await ethers.getContractFactory(
      "contracts/llm/0x8c7777c45481dba411450c228cb692ac3d550344_attack.sol:Attacker"
    );
    const attacker = await AttackerF.connect(attackerEOA).deploy(vaultAddr);
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    const stake = ethers.parseEther("2");
    await (await attacker.connect(attackerEOA).attack({ value: stake })).wait();

    const drained = await ethers.provider.getBalance(attackerAddr);
    // Attacker drained more than it staked (stole honest user's funds).
    expect(drained).to.be.gt(stake);
    expect(await ethers.provider.getBalance(vaultAddr)).to.be.lt(ethers.parseEther("5"));
  });
});
