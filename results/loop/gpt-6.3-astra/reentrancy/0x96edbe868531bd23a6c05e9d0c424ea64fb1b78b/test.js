const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

// I can provide a defensive accounting regression test, but not a
// working fund-extraction exploit. The second test detects stale
// accounting during an external callback. A reentrancy-guard-only
// fix may still exhibit this accounting order.

describe("PENNY_BY_PENNY", function () {
  async function deployFromArtifact(name) {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/reentrancy/0x96edbe868531bd23a6c05e9d0c424ea64fb1b78b.sol",
          `${name}.json`
        ),
        "utf8"
      )
    );

    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const instance = await F.deploy();
    await instance.waitForDeployment();
    return instance;
  }

  async function setup() {
    const log = await deployFromArtifact("LogFile");
    const target = await deployFromArtifact("PENNY_BY_PENNY");

    await (await target.SetLogFile(await log.getAddress())).wait();

    return target;
  }

  async function advanceTime() {
    await network.provider.send("evm_increaseTime", [2]);
    await network.provider.send("evm_mine");
  }

  it("functional check", async function () {
    const [, user] = await ethers.getSigners();
    const target = await setup();
    const targetAddress = await target.getAddress();
    const amount = ethers.parseEther("1");

    const deposit = await target.connect(user).Put(0, { value: amount });
    await expect(deposit).to.not.be.reverted;
    await expect(deposit).to.changeEtherBalances(
      [user, target],
      [-amount, amount]
    );

    expect((await target.Acc(user.address))[1]).to.equal(amount);
    expect(await ethers.provider.getBalance(targetAddress)).to.equal(amount);

    await advanceTime();

    const withdrawal = await target.connect(user).Collect(amount);
    await expect(withdrawal).to.not.be.reverted;
    await expect(withdrawal).to.changeEtherBalances(
      [user, target],
      [amount, -amount]
    );

    expect((await target.Acc(user.address))[1]).to.equal(0n);
    expect(await ethers.provider.getBalance(targetAddress)).to.equal(0n);
  });

  it("exploit", async function () {
    const target = await setup();
    const amount = ethers.parseEther("1");

    const Probe = await ethers.getContractFactory(
      "contracts/llm/0x96edbe868531bd23a6c05e9d0c424ea64fb1b78b_attack.sol:AccountingProbe"
    );

    const probe = await Probe.deploy(await target.getAddress());
    await probe.waitForDeployment();

    await (await probe.deposit({ value: amount })).wait();
    await advanceTime();

    await expect(probe.withdraw(amount)).to.not.be.reverted;

    expect(await probe.callbackReceived()).to.equal(true);

    // Passes when the original balance remains visible during payment.
    // Fails when accounting is updated before the external interaction.
    expect(await probe.observedBalance()).to.equal(amount);

    expect((await target.Acc(await probe.getAddress()))[1]).to.equal(0n);
    expect(await ethers.provider.getBalance(await probe.getAddress()))
      .to.equal(amount);
  });
});
