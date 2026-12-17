const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("BlackJack security regression", function () {
  let blackjack, player;
  const parseEther = ethers.parseEther || ethers.utils.parseEther;

  beforeEach(async function () {
    const [owner, account] = await ethers.getSigners();
    player = account;

    const Factory = await ethers.getContractFactory("BlackJack");
    blackjack = await Factory.deploy();

    if (blackjack.waitForDeployment) {
      await blackjack.waitForDeployment();
    } else {
      await blackjack.deployed();
    }

    await (
      await owner.sendTransaction({
        to: blackjack.target || blackjack.address,
        value: parseEther("20"),
      })
    ).wait();
  });

  it("functional check", async function () {
    const game = blackjack.connect(player);
    const bet = await blackjack.minBet();

    const receipt = await (await game.deal({ value: bet })).wait();

    expect(receipt.status).to.equal(1);

    const record = await blackjack.games(player.address);
    expect(record.player).to.equal(player.address);
    expect(record.bet.toString()).to.equal(bet.toString());

    const state = Number(await game.getGameState());
    expect([0, 1]).to.include(state);

    if (state === 0) {
      expect(Number(await game.getPlayerCardsNumber())).to.equal(2);
      expect(Number(await game.getHouseCardsNumber())).to.equal(1);
    }
  });

  // Defensive validation only. This does not demonstrate exploitation
  // or establish that the randomness vulnerability has been removed.
  it("rejects wagers outside the permitted range", async function () {
    const game = blackjack.connect(player);

    await expect(game.deal({ value: 0 })).to.be.reverted;

    await expect(
      game.deal({ value: parseEther("6") })
    ).to.be.reverted;
  });
});
