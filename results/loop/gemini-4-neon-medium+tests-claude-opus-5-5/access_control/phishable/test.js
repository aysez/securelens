const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("Phishable access_control", function () {
  function loadDatasetFactory(name) {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          `../../artifacts/contracts/dataset/access_control/phishable.sol/${name}.json`
        )
      )
    );
    return ethers.getContractFactory(json.abi, json.bytecode);
  }

  it("functional check", async function () {
    const [owner, user] = await ethers.getSigners();

    const F = await loadDatasetFactory("Phishable");
    const phishable = await F.deploy(owner.address);
    await phishable.waitForDeployment();
    const addr = await phishable.getAddress();

    // Anyone can deposit ether into the contract.
    const deposit = ethers.parseEther("1");
    await (await user.sendTransaction({ to: addr, value: deposit })).wait();
    expect(await ethers.provider.getBalance(addr)).to.equal(deposit);

    // The legitimate owner withdraws all funds to themselves.
    const before = await ethers.provider.getBalance(user.address);
    await (await phishable.connect(owner).withdrawAll(user.address)).wait();

    expect(await ethers.provider.getBalance(addr)).to.equal(0n);
    const after = await ethers.provider.getBalance(user.address);
    expect(after - before).to.equal(deposit);
  });

  it("exploit", async function () {
    const [owner, attackerEOA, user] = await ethers.getSigners();

    const F = await loadDatasetFactory("Phishable");
    const phishable = await F.deploy(owner.address);
    await phishable.waitForDeployment();
    const victimAddr = await phishable.getAddress();

    // Fund the victim contract (owner's funds held here).
    const funds = ethers.parseEther("5");
    await (await user.sendTransaction({ to: victimAddr, value: funds })).wait();
    expect(await ethers.provider.getBalance(victimAddr)).to.equal(funds);

    // Attacker deploys the phishing contract targeting the victim.
    // Deployed from attackerEOA, so `attacker` inside == attackerEOA.
    const AF = await ethers.getContractFactory(
      "contracts/llm/phishable_attack.sol:PhishableAttack"
    );
    const attack = await AF.connect(attackerEOA).deploy(victimAddr);
    await attack.waitForDeployment();
    const attackAddr = await attack.getAddress();

    // The loot flows to the attacker EOA. Measure its balance; note the
    // owner (victim) pays the gas for the phishing tx, not the attacker.
    const attackerBalBefore = await ethers.provider.getBalance(attackerEOA.address);

    // Social-engineering: the owner is tricked into sending a harmless-looking
    // tx to the attacker contract. tx.origin == owner, so the fallback drains
    // all victim funds to the attacker EOA.
    await (await owner.sendTransaction({ to: attackAddr, value: 0 })).wait();

    const attackerBalAfter = await ethers.provider.getBalance(attackerEOA.address);

    // Exploit succeeded: victim drained, attacker EOA holds the loot.
    expect(await ethers.provider.getBalance(victimAddr)).to.equal(0n);
    expect(attackerBalAfter - attackerBalBefore).to.equal(funds);
    expect(attackerBalAfter > attackerBalBefore).to.equal(true);
  });
});
