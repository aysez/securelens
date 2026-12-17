const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("ETH_FUND security regression", function () {
  let fund, log, probe, user;

  const parseEther = ethers.parseEther || ethers.utils.parseEther;
  const amount = parseEther("2");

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
    log = await deploy("Log");
    fund = await deploy("ETH_FUND", await addressOf(log));
    probe = await deploy("WithdrawalProbe", await addressOf(fund));
  });

  it("functional check", async function () {
    await (await fund.connect(user).Deposit({ value: amount })).wait();

    expect((await fund.balances(user.address)).toString())
      .to.equal(amount.toString());

    await ethers.provider.send("evm_mine", []);

    await (await fund.connect(user).CashOut(amount)).wait();

    expect((await fund.balances(user.address)).toString())
      .to.equal("0");

    expect(
      (await ethers.provider.getBalance(await addressOf(fund))).toString()
    ).to.equal("0");
  });

  it("exploit", async function () {
    // Detect stale accounting during the external callback without
    // performing a recursive withdrawal or extracting excess funds.
    const probeAddress = await addressOf(probe);

    await (await probe.deposit({ value: amount })).wait();

    expect((await fund.balances(probeAddress)).toString())
      .to.equal(amount.toString());

    await ethers.provider.send("evm_mine", []);

    await (await probe.withdraw(amount)).wait();

    expect(await probe.callbackObserved()).to.equal(true);
    expect((await probe.received()).toString())
      .to.equal(amount.toString());

    // The original exposes the outstanding credit during payment.
    // A checks-effects-interactions patch makes this assertion fail.
    expect((await probe.balanceDuringCallback()).toString())
      .to.equal(amount.toString());

    expect((await fund.balances(probeAddress)).toString())
      .to.equal("0");
  });
});
