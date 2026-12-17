const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("Overflow defensive regression", function () {
  let target, caller;

  beforeEach(async function () {
    target = await (await ethers.getContractFactory("Overflow")).deploy();
    caller = await (await ethers.getContractFactory("OverflowCaller")).deploy();
    await target.waitForDeployment();
    await caller.waitForDeployment();
  });

  async function balance() {
    return BigInt(await ethers.provider.getStorage(await target.getAddress(), 0));
  }

  it("functional check", async function () {
    const address = await target.getAddress();
    await (await caller.deposit(address, 10n)).wait();
    await (await caller.deposit(address, 25n)).wait();
    expect(await balance()).to.equal(35n);
  });

  it("preserves balance monotonicity for ordinary deposits", async function () {
    const address = await target.getAddress();
    for (const amount of [0n, 1n, 100n, 1000000n]) {
      const before = await balance();
      await (await caller.deposit(address, amount)).wait();
      const after = await balance();
      expect(after).to.equal(before + amount);
      expect(after).to.be.gte(before);
    }
  });
});
