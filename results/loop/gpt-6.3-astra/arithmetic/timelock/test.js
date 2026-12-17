const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("TimeLock", function () {
  let timeLock, user;
  const amount = ethers.parseEther("1");
  const week = 7 * 24 * 60 * 60;

  beforeEach(async function () {
    [user] = await ethers.getSigners();
    const TimeLock = await ethers.getContractFactory("TimeLock");
    timeLock = await TimeLock.deploy();
    await timeLock.waitForDeployment();
  });

  it("functional check", async function () {
    await (await timeLock.deposit({ value: amount })).wait();

    expect(await timeLock.balances(user.address)).to.equal(amount);

    await network.provider.send("evm_increaseTime", [week + 1]);
    await network.provider.send("evm_mine");

    await expect(timeLock.withdraw()).to.changeEtherBalances(
      [timeLock, user],
      [-amount, amount]
    );

    expect(await timeLock.balances(user.address)).to.equal(0n);
  });

  it("security regression: extending the lock preserves withdrawal restrictions", async function () {
    await (await timeLock.deposit({ value: amount })).wait();

    const originalLock = await timeLock.lockTime(user.address);
    const extension = 3600n;

    await (await timeLock.increaseLockTime(extension)).wait();

    expect(await timeLock.lockTime(user.address)).to.equal(
      originalLock + extension
    );

    await network.provider.send("evm_setNextBlockTimestamp", [
      Number(originalLock) + 1,
    ]);

    await expect(timeLock.withdraw()).to.be.reverted;
    expect(await timeLock.balances(user.address)).to.equal(amount);
  });
});
