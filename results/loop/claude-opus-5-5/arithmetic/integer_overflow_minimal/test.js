const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("IntegerOverflowMinimal", function () {
  const json = JSON.parse(
    fs.readFileSync(
      path.join(
        __dirname,
        "../../artifacts/contracts/dataset/arithmetic/integer_overflow_minimal.sol/IntegerOverflowMinimal.json"
      )
    )
  );

  async function deployVictim() {
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const victim = await F.deploy();
    await victim.waitForDeployment();
    return victim;
  }

  it("functional check", async function () {
    const victim = await deployVictim();

    // count starts at 1
    expect(await victim.count()).to.equal(1n);

    // Honest usage: subtract an amount that does not underflow.
    const tx = await victim.run(1);
    await tx.wait();

    // count decreased as expected, no revert, no wrap-around.
    expect(await victim.count()).to.equal(0n);
  });

  it("exploit", async function () {
    const victim = await deployVictim();

    const AttackF = await ethers.getContractFactory(
      "contracts/llm/integer_overflow_minimal_attack.sol:IntegerOverflowMinimalAttack"
    );
    const attacker = await AttackF.deploy(await victim.getAddress());
    await attacker.waitForDeployment();

    const before = await victim.count();
    expect(before).to.equal(1n);

    // Subtract 2 from count (=1) -> underflow wraps to a huge value.
    const tx = await attacker.attack(2);
    await tx.wait();

    const after = await victim.count();
    const MAX_UINT = (1n << 256n) - 1n;

    // Exploit succeeds if count wrapped around to a huge value
    // (underflow), which is impossible under a correct, checked fix.
    expect(after).to.equal(MAX_UINT);
    expect(after > before).to.equal(true);
  });
});
