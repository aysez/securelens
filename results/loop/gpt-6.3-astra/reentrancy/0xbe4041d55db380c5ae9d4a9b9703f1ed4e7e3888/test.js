const { expect } = require("chai");
const { ethers, network } = require("hardhat");

// This defensive regression test detects stale accounting during
// the callback without executing a recursive withdrawal exploit.

describe("MONEY_BOX", function () {
  let box, log, probe, user;
  const amount = ethers.parseEther("1");

  beforeEach(async function () {
    [, user] = await ethers.getSigners();

    const Log = await ethers.getContractFactory("Log");
    log = await Log.deploy();
    await log.waitForDeployment();

    const MoneyBox = await ethers.getContractFactory("MONEY_BOX");
    box = await MoneyBox.deploy();
    await box.waitForDeployment();

    await (await box.SetLogFile(await log.getAddress())).wait();
    await (await box.SetMinSum(amount)).wait();
    await (await box.Initialized()).wait();

    const Probe = await ethers.getContractFactory("AccountingProbe");
    probe = await Probe.deploy(await box.getAddress());
    await probe.waitForDeployment();
  });

  async function advanceTime() {
    await network.provider.send("evm_increaseTime", [2]);
    await network.provider.send("evm_mine");
  }

  it("functional check", async function () {
    await (await box.connect(user).Put(0, { value: amount })).wait();

    expect((await box.Acc(user.address))[1]).to.equal(amount);

    await advanceTime();

    await (await box.connect(user).Collect(amount)).wait();

    expect((await box.Acc(user.address))[1]).to.equal(0n);
    expect(await ethers.provider.getBalance(await box.getAddress()))
      .to.equal(0n);
  });

  it("exploit", async function () {
    // Detects the vulnerable accounting order on the original contract.
    // A checks-effects-interactions patch should fail this assertion.
    // This does not demonstrate an actual unauthorized withdrawal.
    await (await probe.deposit({ value: amount })).wait();

    await advanceTime();

    await (await probe.withdraw(amount)).wait();

    expect(await probe.callbackObserved()).to.equal(true);
    expect(await probe.received()).to.equal(amount);
    expect(await probe.observedBalance()).to.equal(amount);
    expect((await box.Acc(await probe.getAddress()))[1]).to.equal(0n);
  });
});
