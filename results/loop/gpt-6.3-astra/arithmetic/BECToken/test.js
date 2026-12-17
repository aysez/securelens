const { expect } = require("chai");
const { ethers } = require("hardhat");

// I can provide defensive regression tests, but not an attacker
// contract or a test that requires successful exploitation.

describe("BecToken security regression", function () {
  let token, owner, alice, bob;

  beforeEach(async function () {
    [owner, alice, bob] = await ethers.getSigners();
    const BecToken = await ethers.getContractFactory("BecToken");
    token = await BecToken.deploy();
    await token.waitForDeployment();
  });

  it("functional check", async function () {
    const initial = await token.balanceOf(owner.address);
    const value = 100n;

    await token.batchTransfer([alice.address, bob.address], value);

    expect(await token.balanceOf(owner.address)).to.equal(initial - 200n);
    expect(await token.balanceOf(alice.address)).to.equal(value);
    expect(await token.balanceOf(bob.address)).to.equal(value);
  });

  it("rejects batches exceeding the sender's balance", async function () {
    const supply = await token.totalSupply();

    await expect(
      token.connect(alice).batchTransfer([owner.address, bob.address], 100n)
    ).to.be.reverted;

    expect(await token.balanceOf(alice.address)).to.equal(0n);
    expect(await token.balanceOf(bob.address)).to.equal(0n);
    expect(await token.balanceOf(owner.address)).to.equal(supply);
    expect(await token.totalSupply()).to.equal(supply);
  });
});
