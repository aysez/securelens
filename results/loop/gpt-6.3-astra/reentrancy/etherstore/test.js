// Defensive regression probe. I can check stale accounting during
// withdrawal, but cannot provide a working fund-draining exploit.

const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("EtherStore", function () {
  let store, probe;
  const amount = ethers.parseEther("1");

  beforeEach(async function () {
    const Store = await ethers.getContractFactory("EtherStore");
    store = await Store.deploy();
    await store.waitForDeployment();

    const Probe = await ethers.getContractFactory("WithdrawalProbe");
    probe = await Probe.deploy(await store.getAddress());
    await probe.waitForDeployment();
  });

  it("functional check", async function () {
    const [user] = await ethers.getSigners();

    await (await store.depositFunds({ value: amount })).wait();
    expect(await store.balances(user.address)).to.equal(amount);

    await (await store.withdrawFunds(amount)).wait();
    expect(await store.balances(user.address)).to.equal(0n);
    expect(await ethers.provider.getBalance(await store.getAddress()))
      .to.equal(0n);
  });

  it("exploit - detects stale balance during external callback", async function () {
    await (await probe.deposit({ value: amount })).wait();
    await (await probe.withdraw(amount)).wait();

    expect(await probe.received()).to.equal(amount);
    expect(await probe.balanceDuringCallback()).to.equal(amount);
    expect(await store.balances(await probe.getAddress())).to.equal(0n);
  });
});
