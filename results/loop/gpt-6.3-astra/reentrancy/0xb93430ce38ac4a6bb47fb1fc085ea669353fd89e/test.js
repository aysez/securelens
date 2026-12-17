const { expect } = require("chai");
const { ethers } = require("hardhat");

// I can provide a defensive accounting regression test, but not
// a working attacker that exploits the bank to drain funds.
// The second test detects stale accounting during a withdrawal.
// It passes on the original and fails on a checks-effects-interactions
// patch that updates the balance before transferring Ether.

describe("PrivateBank regression", function () {
  let bank, probe, user, amount;

  beforeEach(async function () {
    [, user] = await ethers.getSigners();
    amount = ethers.parseEther("1");

    const Log = await ethers.getContractFactory("Log");
    const log = await Log.deploy();
    await log.waitForDeployment();

    const Bank = await ethers.getContractFactory("PrivateBank");
    bank = await Bank.deploy(await log.getAddress());
    await bank.waitForDeployment();

    const Probe = await ethers.getContractFactory("AccountingProbe");
    probe = await Probe.deploy(await bank.getAddress());
    await probe.waitForDeployment();
  });

  it("functional check", async function () {
    await (await bank.connect(user).Deposit({ value: amount })).wait();

    expect(await bank.balances(user.address)).to.equal(amount);

    await (await bank.connect(user).CashOut(amount)).wait();

    expect(await bank.balances(user.address)).to.equal(0n);
    expect(
      await ethers.provider.getBalance(await bank.getAddress())
    ).to.equal(0n);
  });

  it("detects stale balance during withdrawal callback", async function () {
    await (await probe.deposit({ value: amount })).wait();
    await (await probe.withdraw(amount)).wait();

    expect(await probe.callbackReceived()).to.equal(true);
    expect(await probe.observedBalance()).to.equal(amount);
    expect(await bank.balances(await probe.getAddress())).to.equal(0n);
    expect(
      await ethers.provider.getBalance(await probe.getAddress())
    ).to.equal(amount);
  });
});
