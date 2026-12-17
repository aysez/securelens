const { expect } = require("chai");
const { ethers } = require("hardhat");

// Defensive regression test using ethers v6.
// Checks stale accounting during a callback without executing
// a recursive fund-draining exploit.
describe("Reentrance", function () {
  let target;
  let attacker;
  let user;

  const amount = ethers.parseEther("1");

  beforeEach(async function () {
    [user] = await ethers.getSigners();

    const Target = await ethers.getContractFactory("Reentrance");
    target = await Target.deploy();
    await target.waitForDeployment();

    const Attacker = await ethers.getContractFactory("Attacker");
    attacker = await Attacker.deploy(await target.getAddress());
    await attacker.waitForDeployment();
  });

  it("functional check", async function () {
    await (await target.donate(user.address, { value: amount })).wait();

    expect(await target.balanceOf(user.address)).to.equal(amount);

    await (await target.withdraw(amount)).wait();

    expect(await target.balanceOf(user.address)).to.equal(0n);
    expect(
      await ethers.provider.getBalance(await target.getAddress())
    ).to.equal(0n);
  });

  it("exploit", async function () {
    await (await attacker.deposit({ value: amount })).wait();

    expect(
      await target.balanceOf(await attacker.getAddress())
    ).to.equal(amount);

    await (await attacker.withdraw(amount)).wait();

    expect(await attacker.callbackReceived()).to.equal(true);

    // The original contract exposes the pre-withdrawal balance
    // during the external callback.
    expect(await attacker.balanceDuringCallback()).to.equal(amount);

    expect(
      await target.balanceOf(await attacker.getAddress())
    ).to.equal(0n);
  });
});
