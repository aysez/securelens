const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("EtherLotto", function () {
  let lottery, owner, player;

  beforeEach(async function () {
    [owner, player] = await ethers.getSigners();
    const EtherLotto = await ethers.getContractFactory("EtherLotto");
    lottery = await EtherLotto.deploy();
    await lottery.waitForDeployment();
  });

  it("functional check", async function () {
    expect(await lottery.bank()).to.equal(owner.address);
    expect(await lottery.pot()).to.equal(0n);

    await (await lottery.connect(player).play({ value: 10n })).wait();

    const pot = await lottery.pot();
    expect([0n, 10n]).to.include(pot);
    expect(await ethers.provider.getBalance(await lottery.getAddress()))
      .to.equal(pot);
  });

  it("rejects incorrect ticket amounts", async function () {
    await expect(
      lottery.connect(player).play({ value: 9n })
    ).to.be.reverted;

    await expect(
      lottery.connect(player).play({ value: 11n })
    ).to.be.reverted;

    expect(await lottery.pot()).to.equal(0n);
  });
});
