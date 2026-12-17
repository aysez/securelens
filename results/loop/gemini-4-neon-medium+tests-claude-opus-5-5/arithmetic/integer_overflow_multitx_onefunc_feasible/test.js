const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("IntegerOverflowMultiTxOneFuncFeasible", function () {
  const victimJsonPath = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/arithmetic/integer_overflow_multitx_onefunc_feasible.sol/IntegerOverflowMultiTxOneFuncFeasible.json"
  );

  async function deployVictim() {
    const json = JSON.parse(fs.readFileSync(victimJsonPath));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const victim = await F.deploy();
    await victim.waitForDeployment();
    return victim;
  }

  it("functional check", async function () {
    const victim = await deployVictim();

    // count starts at 1
    expect(await victim.count()).to.equal(1n);

    // First tx initializes (count unchanged)
    await (await victim.run(0)).wait();
    expect(await victim.count()).to.equal(1n);

    // Second tx subtracts a valid amount: 1 - 1 = 0, no underflow
    await (await victim.run(1)).wait();
    expect(await victim.count()).to.equal(0n);
  });

  it("exploit", async function () {
    const victim = await deployVictim();

    const Attacker = await ethers.getContractFactory(
      "contracts/llm/integer_overflow_multitx_onefunc_feasible_attack.sol:IntegerOverflowAttack"
    );
    const attacker = await Attacker.deploy(await victim.getAddress());
    await attacker.waitForDeployment();

    await (await attacker.attack()).wait();

    // count should have underflowed: 1 - 2 = 2^256 - 1
    const maxUint = (1n << 256n) - 1n;
    const after = await victim.count();
    expect(after).to.equal(maxUint);
    expect(after > 1n).to.equal(true);
  });
});
