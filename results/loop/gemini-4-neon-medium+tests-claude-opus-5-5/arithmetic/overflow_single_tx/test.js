const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("IntegerOverflowSingleTransaction arithmetic vulnerability", function () {
  const victimJson = JSON.parse(
    fs.readFileSync(
      path.join(
        __dirname,
        "../../artifacts/contracts/dataset/arithmetic/overflow_single_tx.sol/IntegerOverflowSingleTransaction.json"
      )
    )
  );

  it("functional check", async function () {
    const F = await ethers.getContractFactory(victimJson.abi, victimJson.bytecode);
    const victim = await F.deploy();
    await victim.waitForDeployment();

    // Honest usage: count starts at 1, add a small value, no overflow.
    expect(await victim.count()).to.equal(1n);

    const tx = await victim.overflowaddtostate(5);
    await tx.wait();

    // 1 + 5 = 6, normal arithmetic must succeed and update state.
    expect(await victim.count()).to.equal(6n);
  });

  it("exploit", async function () {
    const Attacker = await ethers.getContractFactory(
      "contracts/llm/overflow_single_tx_attack.sol:OverflowSingleTxAttack"
    );
    const attacker = await Attacker.deploy();
    await attacker.waitForDeployment();

    // Before attack the victim's count is its initial value 1.
    expect(await attacker.victimCount()).to.equal(1n);

    // Single-transaction underflow: 1 - 2 wraps around to a huge number.
    const tx = await attacker.attack();
    await tx.wait();

    const MAX_UINT = (1n << 256n) - 1n;
    const after = await attacker.victimCount();

    // On the vulnerable contract the subtraction underflows and escapes
    // to publicly-readable storage. A correct fix (SafeMath) would revert
    // the attack() call, so this assertion would fail.
    expect(after).to.equal(MAX_UINT);
  });
});
