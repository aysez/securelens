const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("TokenBank defensive regression", function () {
  let bank, token, owner, holder;

  beforeEach(async function () {
    [owner, holder] = await ethers.getSigners();

    bank = await (await ethers.getContractFactory("TokenBank")).deploy();
    await bank.waitForDeployment();

    token = await (await ethers.getContractFactory("MockToken")).deploy();
    await token.waitForDeployment();

    await (await bank.initTokenBank()).wait();
  });

  it("functional check", async function () {
    const deposit = ethers.parseEther("2");

    await (await bank.connect(holder).Deposit({ value: deposit })).wait();

    expect(await bank.Holders(holder.address)).to.equal(deposit);
    expect(await bank.MinDeposit()).to.equal(ethers.parseEther("1"));
  });

  it("credits tokens on a successful authorized withdrawal", async function () {
    const deposit = ethers.parseEther("2");
    const amount = 100n;

    await (await bank.connect(holder).Deposit({ value: deposit })).wait();
    await (await token.mint(await bank.getAddress(), amount)).wait();

    await (
      await bank.connect(owner).WitdrawTokenToHolder(
        holder.address,
        await token.getAddress(),
        amount
      )
    ).wait();

    expect(await token.balanceOf(holder.address)).to.equal(amount);
    expect(await bank.Holders(holder.address)).to.equal(0n);
  });
});
