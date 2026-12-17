const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("IntegerOverflowMultiTxMultiFuncFeasible", function () {
  let target;

  beforeEach(async function () {
    const Factory = await ethers.getContractFactory(
      "IntegerOverflowMultiTxMultiFuncFeasible"
    );
    target = await Factory.deploy();
    await target.waitForDeployment();
  });

  it("functional check", async function () {
    expect(await target.count()).to.equal(1n);

    await (await target.run(1)).wait();
    expect(await target.count()).to.equal(1n);

    await (await target.init()).wait();
    await (await target.run(1)).wait();
    expect(await target.count()).to.equal(0n);
  });

  it("security regression: zero subtraction preserves count", async function () {
    await (await target.init()).wait();

    const before = await target.count();
    await (await target.run(0)).wait();

    expect(await target.count()).to.equal(before);
  });
});
