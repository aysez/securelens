const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("unchecked_low_level_calls 0xbebbfe5b549f5db6e6c78ca97cac19d1fb03082c", function () {
  const artifactPath = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/unchecked_low_level_calls/0xbebbfe5b549f5db6e6c78ca97cac19d1fb03082c.sol/VaultProxy.json"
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
    const vaultAddr = await vault.getAddress();

    const amount = ethers.parseEther("1");

    // Honest deposit (owner == Proxy owner set at deployment).
    await (await vault.connect(owner).deposit({ value: amount })).wait();
    expect(await ethers.provider.getBalance(vaultAddr)).to.equal(amount);

    // Honest withdraw of own funds.
    await (await vault.connect(owner).withdraw(amount)).wait();
    expect(await ethers.provider.getBalance(vaultAddr)).to.equal(0n);
  });

  it("exploit", async function () {
    const vault = await deployVault();
    const vaultAddr = await vault.getAddress();

    const Rejector = await ethers.getContractFactory(
      "contracts/llm/0xbebbfe5b549f5db6e6c78ca97cac19d1fb03082c_attack.sol:Rejector"
    );
    const rejector = await Rejector.deploy();
    await rejector.waitForDeployment();
    const rejectorAddr = await rejector.getAddress();

    const Attacker = await ethers.getContractFactory(
      "contracts/llm/0xbebbfe5b549f5db6e6c78ca97cac19d1fb03082c_attack.sol:UncheckedAttack"
    );
    const attacker = await Attacker.deploy(vaultAddr);
    await attacker.waitForDeployment();

    const amount = ethers.parseEther("1");

    // On the vulnerable contract the unchecked call swallows the failed
    // forward, so this transaction succeeds even though delivery failed.
    // On a fixed contract (return value checked) it reverts.
    await expect(attacker.attack(rejectorAddr, { value: amount })).to.not.be.reverted;

    // Exploit success: the funds were silently lost. The intended recipient
    // received nothing, yet the ether is trapped in the Vault and the tx
    // reported success -- a classic unchecked-low-level-call fund loss.
    expect(await ethers.provider.getBalance(rejectorAddr)).to.equal(0n);
    expect(await ethers.provider.getBalance(vaultAddr)).to.equal(amount);
  });
});
