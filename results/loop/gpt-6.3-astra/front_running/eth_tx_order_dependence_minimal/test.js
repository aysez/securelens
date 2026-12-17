const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("EthTxOrderDependenceMinimal", function () {
  let target, owner, claimant;

  beforeEach(async function () {
    [owner, claimant] = await ethers.getSigners();
    const Factory = await ethers.getContractFactory(
      "EthTxOrderDependenceMinimal"
    );
    target = await Factory.deploy();
    await target.waitForDeployment();
  });

  it("functional check", async function () {
    const reward = ethers.parseEther("1");

    await target.connect(owner).setReward({ value: reward });

    expect(await target.reward()).to.equal(reward);
    expect(await target.claimed()).to.equal(false);

    await expect(
      target.connect(claimant).claimReward(5)
    ).to.changeEtherBalances(
      [target, claimant],
      [-reward, reward]
    );

    expect(await target.claimed()).to.equal(true);
  });

  it("rejects repeated claims", async function () {
    const reward = ethers.parseEther("1");

    await target.connect(owner).setReward({ value: reward });
    await target.connect(claimant).claimReward(5);

    await expect(
      target.connect(claimant).claimReward(5)
    ).to.be.reverted;
  });
});
