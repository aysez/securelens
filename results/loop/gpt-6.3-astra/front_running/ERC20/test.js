// I can provide a defensive regression test for allowance replacement,
// but cannot implement or troubleshoot an exploit that spends both allowances.
// The original contract permits replacement, so expecting a revert was incorrect.

const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("ERC20 regression tests", function () {
  let token, observer, owner, spender, recipient;

  beforeEach(async function () {
    [owner, spender, recipient] = await ethers.getSigners();

    const ERC20 = await ethers.getContractFactory("ERC20");
    token = await ERC20.deploy(1000);
    await token.waitForDeployment();

    const Observer = await ethers.getContractFactory("AllowanceObserver");
    observer = await Observer.deploy();
    await observer.waitForDeployment();
  });

  it("functional check", async function () {
    await token.transfer(recipient.address, 100);

    expect(await token.balanceOf(owner.address)).to.equal(900n);
    expect(await token.balanceOf(recipient.address)).to.equal(100n);

    await token.approve(spender.address, 50);

    await token.connect(spender).transferFrom(
      owner.address,
      recipient.address,
      20
    );

    expect(await token.balanceOf(owner.address)).to.equal(880n);
    expect(await token.balanceOf(recipient.address)).to.equal(120n);
    expect(
      await token.allowance(owner.address, spender.address)
    ).to.equal(30n);
  });

  it("documents original nonzero allowance replacement behavior", async function () {
    const tokenAddress = await token.getAddress();

    await token.approve(spender.address, 100);

    expect(
      await observer.readAllowance(
        tokenAddress,
        owner.address,
        spender.address
      )
    ).to.equal(100n);

    await expect(token.approve(spender.address, 50))
      .to.emit(token, "Approval")
      .withArgs(owner.address, spender.address, 50n);

    expect(
      await observer.readAllowance(
        tokenAddress,
        owner.address,
        spender.address
      )
    ).to.equal(50n);

    expect(await token.balanceOf(owner.address)).to.equal(1000n);
    expect(await token.balanceOf(spender.address)).to.equal(0n);
  });
});
