const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("integer_overflow_1", function () {
  function loadOverflow() {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/arithmetic/integer_overflow_1.sol/Overflow.json"
        )
      )
    );
    return ethers.getContractFactory(json.abi, json.bytecode);
  }

  it("functional check", async function () {
    const F = await loadOverflow();
    const overflow = await F.deploy();
    await overflow.waitForDeployment();

    // Honest user adds reasonable amounts; these must not revert
    // on the original contract nor on any correct fix.
    await expect(overflow.add(100)).to.not.be.reverted;
    await expect(overflow.add(250)).to.not.be.reverted;

    // A further normal, non-overflowing addition also succeeds.
    await expect(overflow.add(1)).to.not.be.reverted;
  });

  it("exploit", async function () {
    const AttackerF = await ethers.getContractFactory(
      "contracts/llm/integer_overflow_1_attack.sol:OverflowAttacker"
    );
    const attacker = await AttackerF.deploy();
    await attacker.waitForDeployment();

    // On the vulnerable contract the overflow wraps around silently and
    // the attack transaction succeeds. On a fixed contract (checked add)
    // the second add reverts, so the whole attack() reverts.
    await expect(attacker.attack()).to.not.be.reverted;
  });
});
