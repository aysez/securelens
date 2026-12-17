const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("OddsAndEvens", function () {
  let game, player1, player2;

  beforeEach(async function () {
    [, player1, player2] = await ethers.getSigners();

    const Factory = await ethers.getContractFactory("OddsAndEvens");
    game = await Factory.deploy();
    await game.waitForDeployment();
  });

  it("functional check", async function () {
    const stake = ethers.parseEther("1");

    await (await game.connect(player1).play(2, {
      value: stake
    })).wait();

    await (await game.connect(player2).play(4, {
      value: stake
    })).wait();

    expect(
      await ethers.provider.getBalance(await game.getAddress())
    ).to.equal(ethers.parseEther("0.2"));

    expect((await game.players(0))[0]).to.equal(ethers.ZeroAddress);
    expect((await game.players(1))[0]).to.equal(ethers.ZeroAddress);
  });

  it("security check: original contract exposes the first choice", async function () {
    const choice = 42n;

    await (await game.connect(player1).play(choice, {
      value: ethers.parseEther("1")
    })).wait();

    const entry = await game.players(0);

    // Expected to pass on the original contract.
    // This establishes public disclosure, not exploit success.
    expect(entry[0]).to.equal(player1.address);
    expect(entry[1]).to.equal(choice);
  });
});
