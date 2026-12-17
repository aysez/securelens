// Hardhat with ethers v6.
// This checks the vulnerable accounting order without executing an exploit.
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("X_WALLET security regression", function () {
  let wallet, probe, user;
  const amount = ethers.parseEther("1");

  beforeEach(async function () {
    [, user] = await ethers.getSigners();

    const Log = await ethers.getContractFactory("Log");
    const log = await Log.deploy();
    await log.waitForDeployment();

    const Wallet = await ethers.getContractFactory("X_WALLET");
    wallet = await Wallet.deploy(await log.getAddress());
    await wallet.waitForDeployment();

    const Probe = await ethers.getContractFactory("WalletProbe");
    probe = await Probe.deploy(await wallet.getAddress());
    await probe.waitForDeployment();
  });

  async function advanceTime() {
    await network.provider.send("evm_increaseTime", [2]);
    await network.provider.send("evm_mine");
  }

  it("functional check", async function () {
    await (await wallet.connect(user).Put(0, { value: amount })).wait();

    expect((await wallet.Acc(user.address))[1]).to.equal(amount);

    await advanceTime();

    await (await wallet.connect(user).Collect(amount)).wait();

    expect((await wallet.Acc(user.address))[1]).to.equal(0n);
    expect(await ethers.provider.getBalance(await wallet.getAddress()))
      .to.equal(0n);
  });

  it("detects stale accounting during withdrawal callback", async function () {
    await (await probe.deposit({ value: amount })).wait();
    await advanceTime();

    await (await probe.withdraw(amount)).wait();

    expect(await probe.callbackReceived()).to.equal(true);

    // Expected on the original contract. A checks-effects-interactions
    // patch should cause this assertion to fail.
    expect(await probe.balanceDuringCallback()).to.equal(amount);

    expect((await wallet.Acc(await probe.getAddress()))[1]).to.equal(0n);
    expect(await ethers.provider.getBalance(await probe.getAddress()))
      .to.equal(amount);
  });
});
