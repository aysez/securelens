const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("Overflow_Add_Safe", function () {
  let target;

  beforeEach(async function () {
    const Factory = await ethers.getContractFactory("Overflow_Add_Safe");
    target = await Factory.deploy();
    await target.waitForDeployment();
  });

  it("functional check", async function () {
    expect(await target.balance()).to.equal(1n);
    await target.add(10n);
    expect(await target.balance()).to.equal(11n);
  });

  it("security regression: rejects overflowing additions", async function () {
    const before = await target.balance();
    await expect(target.add(ethers.MaxUint256)).to.be.reverted;
    expect(await target.balance()).to.equal(before);
  });

  it("accepts the largest valid addition", async function () {
    await target.add(ethers.MaxUint256 - 1n);
    expect(await target.balance()).to.equal(ethers.MaxUint256);
  });
});
