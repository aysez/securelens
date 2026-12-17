const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("IntegerOverflowMappingSym1 arithmetic vulnerability", function () {
  const artifactPath = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/arithmetic/integer_overflow_mapping_sym_1.sol/IntegerOverflowMappingSym1.json"
  );

  async function deployTarget() {
    const json = JSON.parse(fs.readFileSync(artifactPath));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const target = await F.deploy();
    await target.waitForDeployment();
    return target;
  }

  it("functional check", async function () {
    // Honest, in-bounds use of the only state-changing function:
    // subtracting 0 from a (zero) entry must never underflow.
    const target = await deployTarget();

    const k = 42n;

    // A correct contract (vulnerable or fixed) must accept this no-op subtraction.
    await expect(target.init(k, 0)).to.not.be.reverted;

    // Repeating it is still safe (value stays 0, no wrap-around).
    await expect(target.init(k, 0)).to.not.be.reverted;
  });

  it("exploit", async function () {
    const target = await deployTarget();

    const Attacker = await ethers.getContractFactory(
      "contracts/llm/integer_overflow_mapping_sym_1_attack.sol:IntegerOverflowMappingSym1Attack"
    );
    const attacker = await Attacker.deploy(await target.getAddress());
    await attacker.waitForDeployment();

    const k = 1n;
    const v = 1n; // map[k] is 0, so 0 - 1 underflows to 2**256 - 1

    // On the vulnerable contract this single-transaction underflow succeeds
    // silently (no SafeMath / no require). A correct fix rejects the
    // underflow, so this call reverts and the test fails as intended.
    await expect(attacker.attack(k, v)).to.not.be.reverted;

    // Sanity: a second underflowing subtraction also succeeds on the
    // vulnerable contract, confirming unchecked arithmetic.
    await expect(attacker.attack(k, v)).to.not.be.reverted;
  });
});
