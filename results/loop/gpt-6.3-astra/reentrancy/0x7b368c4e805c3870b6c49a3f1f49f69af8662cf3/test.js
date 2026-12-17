const { expect } = require("chai");
const { ethers, network } = require("hardhat");

// This checks callback-time accounting without executing an exploit.
// Both tests should pass on the original implementation.
// A checks-effects-interactions patch should reverse the second assertion.

describe("W_WALLET regression", function () {
  let wallet, observer, user;
  const amount = ethers.parseEther("1");

  beforeEach(async function () {
    [, user] = await ethers.getSigners();

    const Log = await ethers.getContractFactory("Log");
    const log = await Log.deploy();
    await log.waitForDeployment();

    const Wallet = await ethers.getContractFactory("W_WALLET");
    wallet = await Wallet.deploy(await log.getAddress());
    await wallet.waitForDeployment();

    const Observer = await ethers.getContractFactory("WalletObserver");
    observer = await Observer.deploy(await wallet.getAddress());
    await observer.waitForDeployment();
  });

  async function advanceTime() {
    await network.provider.send("evm_increaseTime", [2]);
    await network.provider.send("evm_mine");
  }

  it("functional check", async function () {
    await (await wallet.connect(user).Put(0, { value: amount })).wait();

    expect((await wallet.Acc(user.address))[1]).to.equal(amount);

    await advanceTime();

    await (await wallet.connect(user).Collect(amount)).wait();

    expect((await wallet.Acc(user.address))[1]).to.equal(0n);
    expect(await ethers.provider.getBalance(await wallet.getAddress()))
      .to.equal(0n);
  });

  it("detects stale accounting during withdrawal callback", async function () {
    await (await observer.deposit({ value: amount })).wait();

    await advanceTime();

    await (await observer.withdraw(amount)).wait();

    expect(await observer.received()).to.equal(amount);
    expect(await observer.balanceDuringCallback()).to.equal(amount);
    expect((await wallet.Acc(await observer.getAddress()))[1]).to.equal(0n);
  });
});
