const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("BANK_SAFE security regression", function () {
  let bank, log, probe, user;
  const amount = ethers.parseEther("1");

  beforeEach(async function () {
    [, user] = await ethers.getSigners();

    const LogFile = await ethers.getContractFactory("LogFile");
    log = await LogFile.deploy();
    await log.waitForDeployment();

    const Bank = await ethers.getContractFactory("BANK_SAFE");
    bank = await Bank.deploy();
    await bank.waitForDeployment();

    await (await bank.SetMinSum(amount)).wait();
    await (await bank.SetLogFile(await log.getAddress())).wait();
    await (await bank.Initialized()).wait();

    const Probe = await ethers.getContractFactory("BalanceProbe");
    probe = await Probe.deploy(await bank.getAddress());
    await probe.waitForDeployment();
  });

  it("functional check", async function () {
    await (await bank.connect(user).Deposit({ value: amount })).wait();

    expect(await bank.balances(user.address)).to.equal(amount);

    await (await bank.connect(user).Collect(amount)).wait();

    expect(await bank.balances(user.address)).to.equal(0n);
    expect(
      await ethers.provider.getBalance(await bank.getAddress())
    ).to.equal(0n);
  });

  it("exploit", async function () {
    // Passive detection of stale accounting during the callback.
    // This checks the vulnerable ordering without exploiting it
    // to withdraw additional funds.
    await (await probe.deposit({ value: amount })).wait();
    await (await probe.withdraw(amount)).wait();

    expect(await probe.callbackObserved()).to.equal(true);
    expect(await probe.received()).to.equal(amount);
    expect(await probe.observedBalance()).to.equal(amount);
    expect(await bank.balances(await probe.getAddress())).to.equal(0n);
  });
});
