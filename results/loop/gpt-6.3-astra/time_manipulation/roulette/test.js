const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("Roulette", function () {
  let roulette, player;

  beforeEach(async function () {
    const Roulette = await ethers.getContractFactory("Roulette");
    roulette = await Roulette.deploy({
      value: ethers.parseEther("20"),
    });
    await roulette.waitForDeployment();

    const Player = await ethers.getContractFactory("RoulettePlayer");
    player = await Player.deploy();
    await player.waitForDeployment();
  });

  it("functional check", async function () {
    const tx = await player.bet(await roulette.getAddress(), {
      value: ethers.parseEther("10"),
    });
    const receipt = await tx.wait();
    const block = await ethers.provider.getBlock(receipt.blockNumber);

    expect(await roulette.pastBlockTime()).to.equal(
      BigInt(block.timestamp)
    );

    const rouletteBalance = await ethers.provider.getBalance(
      await roulette.getAddress()
    );
    const playerBalance = await ethers.provider.getBalance(
      await player.getAddress()
    );

    expect(rouletteBalance + playerBalance).to.equal(
      ethers.parseEther("30")
    );
  });

  // Defensive input-validation test, not an exploit reproduction.
  it("rejects incorrect stakes without changing state", async function () {
    const [signer] = await ethers.getSigners();
    const target = await roulette.getAddress();

    for (const stake of ["0", "9", "11"]) {
      await expect(
        signer.sendTransaction({
          to: target,
          value: ethers.parseEther(stake),
        })
      ).to.be.reverted;
    }

    expect(await roulette.pastBlockTime()).to.equal(0n);
    expect(await ethers.provider.getBalance(target)).to.equal(
      ethers.parseEther("20")
    );
  });
});
