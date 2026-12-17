const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("IntegerOverflowAdd", function () {
  const json = JSON.parse(
    fs.readFileSync(
      path.join(
        __dirname,
        "../../artifacts/contracts/dataset/arithmetic/integer_overflow_add.sol/IntegerOverflowAdd.json"
      )
    )
  );

  it("functional check", async function () {
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const victim = await F.deploy();
    await victim.waitForDeployment();

    const before = await victim.count();
    expect(before).to.equal(1n);

    // Honest usage: add a normal, non-overflowing amount.
    const tx = await victim.run(41n);
    await tx.wait();

    const after = await victim.count();
    expect(after).to.equal(42n);
    // Normal arithmetic must strictly increase the counter.
    expect(after > before).to.equal(true);
  });

  it("exploit", async function () {
    const Attacker = await ethers.getContractFactory(
      "contracts/llm/integer_overflow_add_attack.sol:IntegerOverflowAddAttack"
    );
    const attacker = await Attacker.deploy();
    await attacker.waitForDeployment();

    const before = await attacker.victimCount();
    expect(before).to.equal(1n);

    // On the vulnerable contract this succeeds and wraps count around.
    // On a fixed (SafeMath) contract this reverts, failing the test.
    const tx = await attacker.attack();
    await tx.wait();

    const after = await attacker.victimCount();

    // Overflow escaped to storage: 1 + (2^256 - 1) wraps to 0,
    // so the counter DECREASED instead of increasing.
    expect(after).to.equal(0n);
    expect(after < before).to.equal(true);
  });
});
