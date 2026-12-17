const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("GuessTheRandomNumberChallenge", function () {
  let challenge;
  const stake = ethers.parseEther("1");

  beforeEach(async function () {
    const Factory = await ethers.getContractFactory(
      "GuessTheRandomNumberChallenge"
    );
    challenge = await Factory.deploy({ value: stake });
    await challenge.waitForDeployment();
  });

  it("functional check", async function () {
    expect(await challenge.isComplete()).to.equal(false);
    expect(
      await ethers.provider.getBalance(await challenge.getAddress())
    ).to.equal(stake);
  });

  it("rejects guesses with incorrect payment", async function () {
    await expect(challenge.guess(0, { value: 0n })).to.be.reverted;
    await expect(
      challenge.guess(0, { value: ethers.parseEther("2") })
    ).to.be.reverted;

    expect(await challenge.isComplete()).to.equal(false);
  });
});
