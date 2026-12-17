const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("CryptoRoulette", function () {
  let roulette, owner, player;

  beforeEach(async function () {
    [owner, player] = await ethers.getSigners();
    const Factory = await ethers.getContractFactory("CryptoRoulette");
    roulette = await Factory.deploy();
    await roulette.waitForDeployment();
  });

  it("functional check", async function () {
    const price = await roulette.betPrice();

    await (await roulette.connect(player).play(5, {
      value: price
    })).wait();

    const game = await roulette.gamesPlayed(0);
    expect(game[0]).to.equal(player.address);
    expect(game[1]).to.equal(5n);
    expect(await roulette.ownerAddr()).to.equal(owner.address);
  });

  it("rejects underfunded bets", async function () {
    const price = await roulette.betPrice();

    await expect(
      roulette.connect(player).play(5, { value: price - 1n })
    ).to.be.reverted;
  });
});
