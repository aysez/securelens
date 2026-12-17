const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("IntegerOverflowMul arithmetic vulnerability", function () {
  function loadMain() {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/arithmetic/integer_overflow_mul.sol/IntegerOverflowMul.json"
        )
      )
    );
    return ethers.getContractFactory(json.abi, json.bytecode);
  }

  it("functional check", async function () {
    const F = await loadMain();
    const victim = await F.deploy();
    await victim.waitForDeployment();

    // count starts at 2
    expect(await victim.count()).to.equal(2n);

    // Honest usage: multiply by a normal factor.
    const tx = await victim.run(5n);
    await tx.wait();

    // 2 * 5 == 10, no overflow, correct arithmetic.
    expect(await victim.count()).to.equal(10n);
  });

  it("exploit", async function () {
    const F = await loadMain();
    const victim = await F.deploy();
    await victim.waitForDeployment();

    const AttackF = await ethers.getContractFactory(
      "contracts/llm/integer_overflow_mul_attack.sol:IntegerOverflowMulAttack"
    );
    const attacker = await AttackF.deploy(await victim.getAddress());
    await attacker.waitForDeployment();

    const before = await victim.count(); // 2
    expect(before).to.equal(2n);

    // count = 2. Multiplying by 2^255 overflows: 2 * 2^255 = 2^256 == 0 (mod 2^256).
    const overflowInput = 1n << 255n;
    const tx = await attacker.attack(overflowInput);
    await tx.wait();

    const after = await victim.count();

    // Despite multiplying by an astronomically large number, the stored value
    // wrapped around to a smaller value (0). A fixed (SafeMath) contract would
    // have reverted, leaving the attack unable to corrupt storage this way.
    expect(after).to.equal(0n);
    expect(after < before).to.equal(true);
  });
});
