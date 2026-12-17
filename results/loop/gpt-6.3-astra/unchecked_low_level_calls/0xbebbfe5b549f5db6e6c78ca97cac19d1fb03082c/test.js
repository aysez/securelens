const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("VaultProxy regression", function () {
  let vault, receiver;

  beforeEach(async function () {
    vault = await ethers.deployContract("VaultProxy");
    receiver = await ethers.deployContract("MockReceiver");
    await vault.waitForDeployment();
    await receiver.waitForDeployment();
  });

  it("functional check", async function () {
    const amount = ethers.parseEther("1");
    const data = receiver.interface.encodeFunctionData("accept");

    await (
      await vault.proxy(await receiver.getAddress(), data, {
        value: amount,
      })
    ).wait();

    expect(await receiver.received()).to.equal(amount);
  });

  it("credits valid deposits", async function () {
    const [owner] = await ethers.getSigners();
    const amount = ethers.parseEther("1");

    await (await vault.deposit({ value: amount })).wait();

    expect(await vault.Deposits(owner.address)).to.equal(amount);
  });
});
