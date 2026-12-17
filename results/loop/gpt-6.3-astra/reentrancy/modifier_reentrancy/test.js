const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("ModifierEntrancy", function () {
  async function deployTarget() {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/reentrancy/modifier_reentrancy.sol/ModifierEntrancy.json"
        )
      )
    );
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const target = await F.deploy();
    await target.waitForDeployment();
    return target;
  }

  it("functional check", async function () {
    const target = await deployTarget();
    const Honest = await ethers.getContractFactory(
      "contracts/llm/modifier_reentrancy_attack.sol:HonestAirdropRecipient"
    );
    const honest = await Honest.deploy();
    await honest.waitForDeployment();

    const recipient = await honest.getAddress();

    expect(await target.tokenBalance(recipient)).to.equal(0n);

    await expect(honest.claim(await target.getAddress())).to.not.be.reverted;

    expect(await target.tokenBalance(recipient)).to.equal(20n);
  });

  it("exploit", async function () {
    const target = await deployTarget();
    const Attacker = await ethers.getContractFactory(
      "contracts/llm/modifier_reentrancy_attack.sol:ModifierReentrancyAttacker"
    );
    const attacker = await Attacker.deploy();
    await attacker.waitForDeployment();

    const recipient = await attacker.getAddress();

    expect(await target.tokenBalance(recipient)).to.equal(0n);

    await expect(
      attacker["call(address)"](await target.getAddress())
    ).to.not.be.reverted;

    expect(await target.tokenBalance(recipient)).to.equal(40n);
  });
});
