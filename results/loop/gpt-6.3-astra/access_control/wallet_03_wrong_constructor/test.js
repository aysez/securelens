// I can provide functional and defensive regression tests,
// but not an attacker contract or a successful exploitation test.

const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("Wallet", function () {
  let wallet, owner, user, outsider;

  beforeEach(async function () {
    [owner, user, outsider] = await ethers.getSigners();

    const Wallet = await ethers.getContractFactory("Wallet");
    wallet = await Wallet.deploy();
    await wallet.waitForDeployment();
  });

  it("functional check", async function () {
    const amount = ethers.parseEther("1");

    await wallet.connect(user).deposit({ value: amount });

    expect(await ethers.provider.getBalance(wallet.target))
      .to.equal(amount);

    await expect(wallet.connect(user).withdraw(amount))
      .to.changeEtherBalances([wallet, user], [-amount, amount]);
  });

  it("rejects unauthorized migration", async function () {
    const amount = ethers.parseEther("1");
    await wallet.connect(user).deposit({ value: amount });

    await expect(
      wallet.connect(outsider).migrateTo(outsider.address)
    ).to.be.reverted;

    expect(await ethers.provider.getBalance(wallet.target))
      .to.equal(amount);
  });
});
