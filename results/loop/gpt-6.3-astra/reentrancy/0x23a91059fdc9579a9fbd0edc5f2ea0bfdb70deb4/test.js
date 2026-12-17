// Defensive regression test for stale accounting during withdrawal.
// This observes the vulnerability without executing a fund-draining exploit.

const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("PrivateBank", function () {
  let bank, observer, user;
  const amount = ethers.parseEther("1");

  beforeEach(async function () {
    [, user] = await ethers.getSigners();

    const Log = await ethers.getContractFactory("Log");
    const log = await Log.deploy();
    await log.waitForDeployment();

    const Bank = await ethers.getContractFactory("PrivateBank");
    bank = await Bank.deploy(await log.getAddress());
    await bank.waitForDeployment();

    const Observer = await ethers.getContractFactory("WithdrawalObserver");
    observer = await Observer.deploy(await bank.getAddress());
    await observer.waitForDeployment();
  });

  it("functional check", async function () {
    await (await bank.connect(user).Deposit({ value: amount })).wait();
    expect(await bank.balances(user.address)).to.equal(amount);

    await (await bank.connect(user).CashOut(amount)).wait();
    expect(await bank.balances(user.address)).to.equal(0n);
    expect(await ethers.provider.getBalance(await bank.getAddress()))
      .to.equal(0n);
  });

  it("exploit", async function () {
    await (await observer.deposit({ value: amount })).wait();
    expect(await bank.balances(await observer.getAddress()))
      .to.equal(amount);

    await (await observer.withdraw(amount)).wait();

    // The original exposes the full pre-withdrawal balance during callback.
    expect(await observer.balanceDuringCallback()).to.equal(amount);
    expect(await observer.received()).to.equal(amount);
    expect(await bank.balances(await observer.getAddress())).to.equal(0n);
  });
});
