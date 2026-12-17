const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("Phishable", function () {
  let owner, attacker, recipient, target, exploit;
  const amount = ethers.parseEther("1");

  beforeEach(async function () {
    [owner, attacker, recipient] = await ethers.getSigners();

    const Phishable = await ethers.getContractFactory("Phishable", owner);
    target = await Phishable.deploy(owner.address);
    await target.waitForDeployment();

    const Attacker = await ethers.getContractFactory("Attacker", attacker);
    exploit = await Attacker.deploy(await target.getAddress());
    await exploit.waitForDeployment();

    await (
      await owner.sendTransaction({
        to: await target.getAddress(),
        value: amount,
      })
    ).wait();
  });

  it("functional check", async function () {
    const before = await ethers.provider.getBalance(recipient.address);

    await (
      await target.connect(owner).withdrawAll(recipient.address)
    ).wait();

    const after = await ethers.provider.getBalance(recipient.address);
    expect(after - before).to.equal(amount);
    expect(await ethers.provider.getBalance(await target.getAddress()))
      .to.equal(0n);
  });

  it("exploit", async function () {
    const before = await ethers.provider.getBalance(attacker.address);

    await (await exploit.connect(owner).attack()).wait();

    const after = await ethers.provider.getBalance(attacker.address);
    expect(after - before).to.equal(amount);
    expect(await ethers.provider.getBalance(await target.getAddress()))
      .to.equal(0n);
  });
});
