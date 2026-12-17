const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("DosNumber", function () {
  let target;
  let helper;

  beforeEach(async function () {
    const Target = await ethers.getContractFactory("DosNumber");
    target = await Target.deploy();
    await target.waitForDeployment();

    const Helper = await ethers.getContractFactory("DosNumberTestHelper");
    helper = await Helper.deploy();
    await helper.waitForDeployment();
  });

  it("functional check", async function () {
    expect(await target.getLengthArray()).to.equal(0n);
    expect(await target.getRealLengthArray()).to.equal(0n);

    await (await helper.insert(await target.getAddress(), 42, 5)).wait();

    expect(await target.getLengthArray()).to.equal(5n);
    expect(await target.getRealLengthArray()).to.equal(5n);
  });

  // Defensive boundary check. This does not reproduce the exploit.
  it("preserves state when clearing below the required threshold", async function () {
    await (await target.insertNnumbers(42, 5)).wait();

    await expect(target.clearDOS()).to.be.reverted;

    expect(await target.getLengthArray()).to.equal(5n);
    expect(await target.getRealLengthArray()).to.equal(5n);
  });
});
