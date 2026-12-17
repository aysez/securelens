// I can provide defensive regression checks, but cannot develop
// or troubleshoot an exploit to make an attack succeed.

const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("TimedCrowdsale", function () {
  let sale, checker;
  const deadline = 1546300800;

  beforeEach(async function () {
    const Sale = await ethers.getContractFactory("TimedCrowdsale");
    sale = await Sale.deploy();
    await sale.waitForDeployment();

    const Checker = await ethers.getContractFactory("SaleChecker");
    checker = await Checker.deploy();
    await checker.waitForDeployment();
  });

  it("functional check", async function () {
    const block = await ethers.provider.getBlock("latest");
    const expected = block.timestamp >= deadline;

    expect(await sale.isSaleFinished()).to.equal(expected);
    expect(await checker.check(await sale.getAddress())).to.equal(expected);
  });

  it("returns consistent results for different callers", async function () {
    const [first, second] = await ethers.getSigners();
    const result = await sale.connect(first).isSaleFinished();

    expect(await sale.connect(second).isSaleFinished()).to.equal(result);
    expect(await checker.check(await sale.getAddress())).to.equal(result);
  });
});
