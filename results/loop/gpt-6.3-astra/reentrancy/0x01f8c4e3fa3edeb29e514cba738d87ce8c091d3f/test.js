const { expect } = require("chai");
const { ethers } = require("hardhat");

// Defensive regression test for stale accounting during callbacks.
// This detects the vulnerable ordering without executing an exploit.

describe("PERSONAL_BANK", function () {
  let bank, logger, observer, user;

  const parseEther = ethers.parseEther || ethers.utils.parseEther;
  const amount = parseEther("1");

  async function deploy(name, ...args) {
    const factory = await ethers.getContractFactory(name);
    const contract = await factory.deploy(...args);

    if (contract.waitForDeployment) {
      await contract.waitForDeployment();
    } else {
      await contract.deployed();
    }

    return contract;
  }

  async function addressOf(contract) {
    return contract.getAddress
      ? await contract.getAddress()
      : contract.address;
  }

  beforeEach(async function () {
    [, user] = await ethers.getSigners();

    logger = await deploy("LogFile");
    bank = await deploy("PERSONAL_BANK");

    await (await bank.SetLogFile(await addressOf(logger))).wait();
    await (await bank.Initialized()).wait();

    observer = await deploy("BalanceObserver", await addressOf(bank));
  });

  it("functional check", async function () {
    await (await bank.connect(user).Deposit({ value: amount })).wait();

    expect((await bank.balances(user.address)).toString())
      .to.equal(amount.toString());

    await (await bank.connect(user).Collect(amount)).wait();

    expect((await bank.balances(user.address)).toString())
      .to.equal("0");

    expect(
      (await ethers.provider.getBalance(await addressOf(bank))).toString()
    ).to.equal("0");
  });

  it("detects stale balance during withdrawal callback", async function () {
    await (await observer.deposit({ value: amount })).wait();
    await (await observer.withdraw(amount)).wait();

    expect(await observer.callbackReceived()).to.equal(true);

    // Passes on the original contract because accounting occurs
    // after the external call. A checks-effects-interactions patch
    // should cause this assertion to fail.
    expect((await observer.observedBalance()).toString())
      .to.equal(amount.toString());

    expect(
      (await bank.balances(await addressOf(observer))).toString()
    ).to.equal("0");
  });
});
