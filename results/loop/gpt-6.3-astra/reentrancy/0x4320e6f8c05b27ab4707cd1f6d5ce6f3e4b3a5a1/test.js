const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("ACCURAL_DEPOSIT", function () {
  let target, logger, observer;
  const amount = ethers.parseEther("1");

  beforeEach(async function () {
    const Logger = await ethers.getContractFactory("LogFile");
    logger = await Logger.deploy();
    await logger.waitForDeployment();

    const Target = await ethers.getContractFactory("ACCURAL_DEPOSIT");
    target = await Target.deploy();
    await target.waitForDeployment();

    await (await target.SetLogFile(await logger.getAddress())).wait();
    await (await target.Initialized()).wait();

    const Observer = await ethers.getContractFactory("BalanceObserver");
    observer = await Observer.deploy(await target.getAddress());
    await observer.waitForDeployment();
  });

  it("functional check", async function () {
    const [user] = await ethers.getSigners();

    await (await target.Deposit({ value: amount })).wait();
    expect(await target.balances(user.address)).to.equal(amount);

    await (await target.Collect(amount)).wait();
    expect(await target.balances(user.address)).to.equal(0n);
  });

  it("detects stale balance during withdrawal", async function () {
    await (await observer.deposit({ value: amount })).wait();
    await (await observer.withdraw(amount)).wait();

    expect(await observer.callbackReceived()).to.equal(true);
    expect(await observer.observedBalance()).to.equal(amount);
    expect(await target.balances(await observer.getAddress())).to.equal(0n);
  });
});
