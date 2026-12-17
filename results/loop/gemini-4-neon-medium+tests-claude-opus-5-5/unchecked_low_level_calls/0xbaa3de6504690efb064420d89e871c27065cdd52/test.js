const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("unchecked_low_level_calls: VaultProxy", function () {
  const artifactPath = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/unchecked_low_level_calls/0xbaa3de6504690efb064420d89e871c27065cdd52.sol/VaultProxy.json"
  );

  async function deployVault() {
    const json = JSON.parse(fs.readFileSync(artifactPath));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const vault = await F.deploy();
    await vault.waitForDeployment();
    return vault;
  }

  it("functional check", async function () {
    const [owner] = await ethers.getSigners();
    const vault = await deployVault();
    const addr = await vault.getAddress();

    const amount = ethers.parseEther("0.5");

    // Honest deposit by the owner.
    await (await vault.connect(owner).deposit({ value: amount })).wait();
    expect(await ethers.provider.getBalance(addr)).to.equal(amount);
    expect(await vault.Deposits(owner.address)).to.equal(amount);

    // Honest withdraw of own funds.
    await (await vault.connect(owner).withdraw(amount)).wait();
    expect(await ethers.provider.getBalance(addr)).to.equal(0n);
  });

  it("exploit", async function () {
    const vault = await deployVault();
    const vaultAddr = await vault.getAddress();

    const Attack = await ethers.getContractFactory(
      "contracts/llm/0xbaa3de6504690efb064420d89e871c27065cdd52_attack.sol:Attack"
    );
    const attacker = await Attack.deploy(vaultAddr);
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    const sendAmount = ethers.parseEther("1");
    const vaultBefore = await ethers.provider.getBalance(vaultAddr);

    // On the vulnerable contract the inner low-level call fails (the target
    // rejects the ether) but proxy() does NOT check the return value, so the
    // whole transaction still succeeds and the ether is lost into the Vault.
    // On a fixed contract the call result is checked -> the tx reverts.
    await expect(attacker.attack({ value: sendAmount })).to.not.be.reverted;

    const vaultAfter = await ethers.provider.getBalance(vaultAddr);
    const attackerBal = await ethers.provider.getBalance(attackerAddr);

    // Funds silently swallowed: they never reached the intended target and are
    // now stuck in the Vault, while the sender/attacker contract is left empty.
    expect(vaultAfter - vaultBefore).to.equal(sendAmount);
    expect(attackerBal).to.equal(0n);
  });
});
