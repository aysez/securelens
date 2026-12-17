const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("Overflow_Add arithmetic vulnerability", function () {
  function loadFromDataset(name) {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/arithmetic/overflow_simple_add.sol/" +
            name +
            ".json"
        )
      )
    );
    return ethers.getContractFactory(json.abi, json.bytecode);
  }

  it("functional check", async function () {
    const F = await loadFromDataset("Overflow_Add");
    const c = await F.deploy();
    await c.waitForDeployment();

    const before = await c.balance();
    expect(before).to.equal(1n);

    // Honest user adds a normal deposit; balance should increase accordingly.
    const tx = await c.add(41n);
    await tx.wait();

    const after = await c.balance();
    expect(after).to.equal(before + 41n);
    expect(after > before).to.equal(true);
  });

  it("exploit", async function () {
    const Attacker = await ethers.getContractFactory(
      "contracts/llm/overflow_simple_add_attack.sol:Overflow_Add_Attack"
    );
    const attacker = await Attacker.deploy();
    await attacker.waitForDeployment();

    const before = await attacker.victimBalance();
    expect(before).to.equal(1n);

    // Trigger the overflow: balance (1) + (2^256 - 1) wraps around to 0.
    const tx = await attacker.attack();
    await tx.wait();

    const after = await attacker.victimBalance();

    // On the vulnerable contract the balance wraps around and ends up
    // SMALLER than before the "add" (impossible without overflow).
    expect(after).to.equal(0n);
    expect(after < before).to.equal(true);
  });
});
