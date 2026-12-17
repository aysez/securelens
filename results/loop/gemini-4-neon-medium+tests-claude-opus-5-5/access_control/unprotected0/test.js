const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("Unprotected access control", function () {
  function loadVictim() {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/access_control/unprotected0.sol/Unprotected.json"
        )
      )
    );
    return ethers.getContractFactory(json.abi, json.bytecode);
  }

  it("functional check", async function () {
    const [owner, user] = await ethers.getSigners();

    const F = await loadVictim();
    const victim = await F.connect(owner).deploy();
    await victim.waitForDeployment();

    // The owner (deployer) uses the intended functionality: hand over
    // ownership to another address. This must not revert on the original
    // contract nor on any correct fix (owner is always allowed).
    await expect(victim.connect(owner).changeOwner(user.address)).to.not.be
      .reverted;
  });

  it("exploit", async function () {
    const [owner, attackerEOA] = await ethers.getSigners();

    const F = await loadVictim();
    const victim = await F.connect(owner).deploy();
    await victim.waitForDeployment();
    const victimAddr = await victim.getAddress();

    const AF = await ethers.getContractFactory(
      "contracts/llm/unprotected0_attack.sol:UnprotectedAttacker"
    );
    const attacker = await AF.connect(attackerEOA).deploy(victimAddr);
    await attacker.waitForDeployment();

    // On the vulnerable contract an unrelated attacker can seize ownership.
    // On a fixed (onlyowner) contract this call reverts -> test fails.
    await expect(attacker.connect(attackerEOA).attack()).to.not.be.reverted;

    // Having taken ownership, the attacker can keep reassigning it, which
    // only succeeds if the takeover actually worked (confirms control).
    await expect(
      attacker.connect(attackerEOA).proveControl(attackerEOA.address)
    ).to.not.be.reverted;
  });
});
