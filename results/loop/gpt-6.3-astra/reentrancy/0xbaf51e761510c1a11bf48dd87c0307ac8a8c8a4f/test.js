const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("ETH_VAULT regression", function () {
  let vault, probe;

  const parseEther = (value) =>
    ethers.parseEther
      ? ethers.parseEther(value)
      : ethers.utils.parseEther(value);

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

  async function addressOf(instance) {
    return instance.getAddress
      ? await instance.getAddress()
      : instance.address;
  }

  beforeEach(async function () {
    const log = await deploy("Log");
    vault = await deploy("ETH_VAULT", await addressOf(log));
    probe = await deploy("AccountingProbe", await addressOf(vault));
  });

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const amount = parseEther("2");

    await (await vault.connect(user).Deposit({ value: amount })).wait();

    expect((await vault.balances(user.address)).toString())
      .to.equal(amount.toString());

    await (await vault.connect(user).CashOut(amount)).wait();

    expect((await vault.balances(user.address)).toString())
      .to.equal("0");
  });

  it("exploit", async function () {
    // Detects stale accounting without exploiting it to extract funds.
    const amount = parseEther("2");
    const probeAddress = await addressOf(probe);

    await (await probe.deposit({ value: amount })).wait();
    await (await probe.withdraw(amount)).wait();

    expect(await probe.callbackReceived()).to.equal(true);

    // The original contract exposes the pre-withdrawal balance.
    expect((await probe.observedBalance()).toString())
      .to.equal(amount.toString());

    expect((await vault.balances(probeAddress)).toString())
      .to.equal("0");
  });
});
