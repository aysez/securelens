const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("PoCGame regression", function () {
  let game, whale, player, amount;

  beforeEach(async function () {
    [, player] = await ethers.getSigners();

    const Whale = await ethers.getContractFactory("MockWhale");
    whale = await Whale.deploy();
    await whale.waitForDeployment();

    amount = ethers.parseEther("0.01");

    const Game = await ethers.getContractFactory("PoCGame");
    game = await Game.deploy(await whale.getAddress(), amount);
    await game.waitForDeployment();

    await (await game.OpenToThePublic()).wait();
  });

  it("functional check", async function () {
    await expect(game.connect(player).donate({ value: amount }))
      .to.emit(game, "Donate")
      .withArgs(amount, await whale.getAddress(), player.address);

    expect(await whale.received()).to.equal(amount);
    expect(await game.ethBalance()).to.equal(0n);

    await (await game.connect(player).wager({ value: amount })).wait();

    expect(await game.hasPlayerWagered(player.address)).to.equal(true);
    expect(await game.ethBalance()).to.equal(amount);
    expect(await game.winnersPot()).to.equal(amount / 2n);
  });

  it("donation accounting matches actual ETH received", async function () {
    const recipient = await whale.getAddress();
    const before = await ethers.provider.getBalance(recipient);

    await (await game.connect(player).donate({ value: amount })).wait();

    const after = await ethers.provider.getBalance(recipient);

    expect(after - before).to.equal(amount);
    expect(await whale.received()).to.equal(amount);
    expect(await game.ethBalance()).to.equal(0n);
  });

  // This defensive check covers successful payment accounting.
  // It does not establish exploit success or prove patch effectiveness.
});
