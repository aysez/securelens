const { expect } = require("chai");
const { ethers } = require("hardhat");

// Defensive regression test using ethers v6.
// I can provide a passive accounting check, but not a working
// reentrancy exploit. Both checks below target the original contract.

describe("PRIVATE_ETH_CELL", function () {
  let cell, logger, probe, user;
  const amount = ethers.parseEther("1");

  beforeEach(async function () {
    [, user] = await ethers.getSigners();

    logger = await ethers.deployContract("LogFile");
    await logger.waitForDeployment();

    cell = await ethers.deployContract("PRIVATE_ETH_CELL");
    await cell.waitForDeployment();

    await (await cell.SetMinSum(amount)).wait();
    await (await cell.SetLogFile(await logger.getAddress())).wait();
    await (await cell.Initialized()).wait();

    probe = await ethers.deployContract("AccountingProbe", [
      await cell.getAddress(),
    ]);
    await probe.waitForDeployment();
  });

  it("functional check", async function () {
    await (await cell.connect(user).Deposit({ value: amount })).wait();

    expect(await cell.balances(user.address)).to.equal(amount);

    await (await cell.connect(user).Collect(amount)).wait();

    expect(await cell.balances(user.address)).to.equal(0n);
    expect(await ethers.provider.getBalance(await cell.getAddress()))
      .to.equal(0n);
  });

  it("detects stale accounting during payment", async function () {
    await (await probe.deposit({ value: amount })).wait();
    await (await probe.withdraw(amount)).wait();

    expect(await probe.received()).to.equal(amount);
    expect(await probe.observedBalance()).to.equal(amount);
    expect(await cell.balances(await probe.getAddress())).to.equal(0n);

    // A checks-effects-interactions patch should change the
    // observedBalance expectation to 0n.
  });
});
