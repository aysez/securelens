const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("DEP_BANK regression", function () {
  let bank, log, probe, user;
  const parseEther = ethers.parseEther || ethers.utils.parseEther;
  const amount = parseEther("1");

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

  function addressOf(instance) {
    return instance.target || instance.address;
  }

  beforeEach(async function () {
    [, user] = await ethers.getSigners();

    log = await deploy("LogFile");
    bank = await deploy("DEP_BANK");

    await (await bank.SetMinSum(amount)).wait();
    await (await bank.SetLogFile(addressOf(log))).wait();
    await (await bank.Initialized()).wait();

    probe = await deploy("BalanceProbe", addressOf(bank));
  });

  it("functional check", async function () {
    await (await bank.connect(user).Deposit({ value: amount })).wait();

    expect((await bank.balances(user.address)).toString())
      .to.equal(amount.toString());

    await (await bank.connect(user).Collect(amount)).wait();

    expect((await bank.balances(user.address)).toString())
      .to.equal("0");

    expect(
      (await ethers.provider.getBalance(addressOf(bank))).toString()
    ).to.equal("0");
  });

  // I can provide a defensive accounting probe, but not a
  // working attacker that recursively extracts funds.
  // This test detects stale accounting during the callback.
  // It should pass on the original and fail after a correct
  // checks-effects-interactions patch.
  it("exploit", async function () {
    await (await probe.deposit({ value: amount })).wait();
    await (await probe.withdraw(amount)).wait();

    expect(await probe.received()).to.equal(true);

    expect((await probe.observedBalance()).toString())
      .to.equal(amount.toString());

    expect(
      (await bank.balances(addressOf(probe))).toString()
    ).to.equal("0");
  });
});
