const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("PredictTheBlockHashChallenge", function () {
  let challenge, player;
  const stake = ethers.parseEther("1");

  beforeEach(async function () {
    [, player] = await ethers.getSigners();

    const Challenge = await ethers.getContractFactory(
      "PredictTheBlockHashChallenge"
    );

    challenge = await Challenge.deploy({ value: stake });
    await challenge.waitForDeployment();
  });

  it("functional check", async function () {
    const guess = ethers.keccak256(
      ethers.toUtf8Bytes("regression-test")
    );

    await expect(
      challenge.connect(player).lockInGuess(guess, { value: stake })
    ).to.not.be.reverted;

    expect(
      await ethers.provider.getBalance(await challenge.getAddress())
    ).to.equal(stake * 2n);

    await expect(
      challenge.connect(player).lockInGuess(guess, { value: stake })
    ).to.be.reverted;
  });

  it("rejects premature settlement", async function () {
    const guess = ethers.keccak256(
      ethers.toUtf8Bytes("another-guess")
    );

    await challenge.connect(player).lockInGuess(guess, {
      value: stake,
    });

    await expect(
      challenge.connect(player).settle()
    ).to.be.reverted;
  });
});
