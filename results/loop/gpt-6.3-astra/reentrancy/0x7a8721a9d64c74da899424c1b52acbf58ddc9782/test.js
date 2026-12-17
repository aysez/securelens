const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("PrivateDeposit security regression", function () {
  async function deployTarget() {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/reentrancy/0x7a8721a9d64c74da899424c1b52acbf58ddc9782.sol/PrivateDeposit.json"
        ),
        "utf8"
      )
    );

    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const target = await F.deploy();
    await target.waitForDeployment();
    return target;
  }

  it("functional check", async function () {
    const [, user] = await ethers.getSigners();
    const target = await deployTarget();
    const amount = ethers.parseEther("1");

    await expect(
      target.connect(user).Deposit({ value: amount })
    ).to.changeEtherBalances([user, target], [-amount, amount]);

    expect(await target.balances(user.address)).to.equal(amount);

    await expect(
      target.connect(user).CashOut(amount)
    ).to.changeEtherBalances([user, target], [amount, -amount]);

    expect(await target.balances(user.address)).to.equal(0n);
    expect(await ethers.provider.getBalance(await target.getAddress()))
      .to.equal(0n);
  });

  it("exploit", async function () {
    // I can provide a defensive accounting probe, but cannot provide
    // a working fund-extraction exploit. This test detects stale
    // accounting during the callback. A mutex-only fix may still
    // exhibit this observation despite preventing reentrancy.
    const target = await deployTarget();
    const amount = ethers.parseEther("1");

    const Probe = await ethers.getContractFactory(
      "contracts/llm/0x7a8721a9d64c74da899424c1b52acbf58ddc9782_attack.sol:WithdrawalProbe"
    );

    const probe = await Probe.deploy(await target.getAddress());
    await probe.waitForDeployment();

    const probeAddress = await probe.getAddress();

    await expect(probe.deposit({ value: amount })).to.not.be.reverted;
    expect(await target.balances(probeAddress)).to.equal(amount);

    await expect(probe.withdraw(amount)).to.not.be.reverted;

    expect(await probe.callbackReceived()).to.equal(true);
    expect(await probe.observedBalance()).to.equal(amount);
    expect(await target.balances(probeAddress)).to.equal(0n);
    expect(await ethers.provider.getBalance(probeAddress)).to.equal(amount);
  });
});
