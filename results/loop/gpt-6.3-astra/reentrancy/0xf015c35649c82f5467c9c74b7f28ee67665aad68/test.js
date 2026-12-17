const { expect } = require("chai");
const { ethers, network } = require("hardhat");

// This defensive probe detects stale accounting during a callback.
// It does not execute a recursive withdrawal exploit.

describe("MY_BANK regression", function () {
  let bank, probe, user;
  const amount = ethers.parseEther("1");

  async function advanceTime() {
    await network.provider.send("evm_increaseTime", [2]);
    await network.provider.send("evm_mine");
  }

  beforeEach(async function () {
    [, user] = await ethers.getSigners();

    const Log = await ethers.getContractFactory("Log");
    const log = await Log.deploy();
    await log.waitForDeployment();

    const Bank = await ethers.getContractFactory("MY_BANK");
    bank = await Bank.deploy(await log.getAddress());
    await bank.waitForDeployment();

    const Probe = await ethers.getContractFactory("WithdrawalProbe");
    probe = await Probe.deploy(await bank.getAddress());
    await probe.waitForDeployment();
  });

  it("functional check", async function () {
    await (await bank.connect(user).Put(0, { value: amount })).wait();

    expect((await bank.Acc(user.address))[1]).to.equal(amount);

    await advanceTime();
    await (await bank.connect(user).Collect(amount)).wait();

    expect((await bank.Acc(user.address))[1]).to.equal(0n);
    expect(await ethers.provider.getBalance(await bank.getAddress()))
      .to.equal(0n);
  });

  it("exploit condition: stale balance visible during withdrawal", async function () {
    await (await probe.deposit({ value: amount })).wait();
    await advanceTime();
    await (await probe.withdraw(amount)).wait();

    expect(await probe.callbacks()).to.equal(1n);
    expect(await probe.received()).to.equal(amount);
    expect(await probe.observedBalance()).to.equal(amount);
    expect((await bank.Acc(await probe.getAddress()))[1]).to.equal(0n);
  });
});
