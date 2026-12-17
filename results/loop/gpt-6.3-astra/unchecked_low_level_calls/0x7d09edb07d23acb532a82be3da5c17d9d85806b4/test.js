const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("PoCGame", function () {
  let game, receiver, owner, player;
  const amount = ethers.parseEther("0.01");

  beforeEach(async function () {
    [owner, player] = await ethers.getSigners();

    const Receiver = await ethers.getContractFactory("DonationReceiver");
    receiver = await Receiver.deploy();
    await receiver.waitForDeployment();

    const Game = await ethers.getContractFactory("PoCGame");
    game = await Game.deploy(await receiver.getAddress(), amount);
    await game.waitForDeployment();

    await (await game.OpenToThePublic()).wait();
  });

  it("functional check", async function () {
    await expect(game.connect(player).wager({ value: amount }))
      .to.emit(game, "Wager")
      .withArgs(amount, player.address);

    expect(await game.hasPlayerWagered(player.address)).to.equal(true);
    expect(await game.ethBalance()).to.equal(amount);
  });

  it("donation accounting matches actual payment", async function () {
    const address = await receiver.getAddress();
    const before = await ethers.provider.getBalance(address);

    await expect(game.connect(player).donate({ value: amount }))
      .to.emit(game, "Donate")
      .withArgs(amount, address, player.address);

    const after = await ethers.provider.getBalance(address);

    expect(after - before).to.equal(amount);
    expect(await receiver.received()).to.equal(amount);
    expect(await game.ethBalance()).to.equal(0n);
  });
});
