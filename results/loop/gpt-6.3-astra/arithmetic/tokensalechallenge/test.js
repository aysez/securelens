const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("TokenSaleChallenge", function () {
  let sale, player;
  const price = ethers.parseEther("1");

  beforeEach(async function () {
    [, player] = await ethers.getSigners();

    const Factory = await ethers.getContractFactory(
      "TokenSaleChallenge"
    );

    sale = await Factory.deploy(player.address, {
      value: price,
    });
    await sale.waitForDeployment();
  });

  it("functional check", async function () {
    await sale.connect(player).buy(1n, { value: price });

    expect(await sale.balanceOf(player.address)).to.equal(1n);

    await sale.connect(player).sell(1n);

    expect(await sale.balanceOf(player.address)).to.equal(0n);
    expect(await sale.isComplete()).to.equal(false);
    expect(
      await ethers.provider.getBalance(await sale.getAddress())
    ).to.equal(price);
  });

  it("rejects underpayment without changing balances", async function () {
    await expect(
      sale.connect(player).buy(2n, { value: price })
    ).to.be.reverted;

    expect(await sale.balanceOf(player.address)).to.equal(0n);
    expect(
      await ethers.provider.getBalance(await sale.getAddress())
    ).to.equal(price);
    expect(await sale.isComplete()).to.equal(false);
  });
});
