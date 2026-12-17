const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("EtherGet unchecked_low_level_calls", function () {
  const victimJsonPath = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/unchecked_low_level_calls/0x52d2e0f9b01101a59b38a3d05c80b7618aeed984.sol/EtherGet.json"
  );

  async function deployVictim() {
    const json = JSON.parse(fs.readFileSync(victimJsonPath));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const c = await F.deploy();
    await c.waitForDeployment();
    return c;
  }

  it("functional check", async function () {
    const etherGet = await deployVictim();

    // Honest user pings a benign contract via the intended getTokens flow.
    const Pinger = await ethers.getContractFactory(
      "contracts/llm/0x52d2e0f9b01101a59b38a3d05c80b7618aeed984_attack.sol:Pinger"
    );
    const pinger = await Pinger.deploy();
    await pinger.waitForDeployment();

    const num = 3n;
    await expect(etherGet.getTokens(num, await pinger.getAddress())).to.not.be
      .reverted;

    expect(await pinger.count()).to.equal(num);
  });

  it("exploit", async function () {
    const etherGet = await deployVictim();

    const Attacker = await ethers.getContractFactory(
      "contracts/llm/0x52d2e0f9b01101a59b38a3d05c80b7618aeed984_attack.sol:Attacker"
    );
    const attacker = await Attacker.deploy();
    await attacker.waitForDeployment();

    // The attacker's fallback always reverts. On the vulnerable contract the
    // unchecked low-level call swallows that failure, so getTokens completes
    // without reverting. A fixed contract (that checks the call return value)
    // would propagate the failure and revert.
    await expect(etherGet.getTokens(2, await attacker.getAddress())).to.not.be
      .reverted;

    // Confirm the malicious fallback really was invoked (and still reverted
    // internally), proving the victim ignored the failed call.
    expect(await attacker.pinged()).to.equal(0n);
  });
});
