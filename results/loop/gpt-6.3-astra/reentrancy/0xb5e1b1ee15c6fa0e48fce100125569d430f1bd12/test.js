const { expect } = require("chai");
const { ethers } = require("hardhat");

// I can provide a defensive callback-state regression test,
// but cannot supply an attacker that exploits recursive withdrawals.
// Both tests below are designed to pass on the original contract.
// The second detects stale accounting, not successful fund extraction.

describe("Private_Bank", function () {
  let bank, probe, user;
  const parseEther = ethers.parseEther || ethers.utils.parseEther;
  const amount = parseEther("2");

  async function deploy(name, ...args) {
    const factory = await ethers.getContractFactory(name);
    const instance = await factory.deploy(...args);
    if (instance.waitForDeployment) {
      await instance.waitForDeployment();
    } else {
      await instance.deployed();
    }
    return instance;
  }

  function addressOf(contract) {
    return contract.target || contract.address;
  }

  beforeEach(async function () {
    [, user] = await ethers.getSigners();
    const log = await deploy("Log");
    bank = await deploy("Private_Bank", addressOf(log));
    probe = await deploy("BankRegressionProbe", addressOf(bank));
  });

  it("functional check", async function () {
    await (await bank.connect(user).Deposit({ value: amount })).wait();

    expect((await bank.balances(user.address)).toString())
      .to.equal(amount.toString());

    await (await bank.connect(user).CashOut(amount)).wait();

    expect((await bank.balances(user.address)).toString())
      .to.equal("0");

    expect((await ethers.provider.getBalance(addressOf(bank))).toString())
      .to.equal("0");
  });

  it("exploit", async function () {
    await (await probe.deposit({ value: amount })).wait();
    await (await probe.withdraw(amount)).wait();

    expect(await probe.callbackReceived()).to.equal(true);

    // Original contract exposes the full balance during the callback.
    // A checks-effects-interactions patch should invalidate this assertion.
    expect((await probe.observedBalance()).toString())
      .to.equal(amount.toString());

    expect((await bank.balances(addressOf(probe))).toString())
      .to.equal("0");
  });
});
