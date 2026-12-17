const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("Missing - access control regression", function () {
  async function deployMissing() {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/access_control/incorrect_constructor_name3.sol/Missing.json"
        )
      )
    );
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const victim = await F.deploy();
    await victim.waitForDeployment();
    return victim;
  }

  it("functional check", async function () {
    const [, user] = await ethers.getSigners();
    const victim = await deployMissing();
    const target = await victim.getAddress();
    const amount = ethers.parseEther("1");

    expect(await ethers.provider.getBalance(target)).to.equal(0n);

    const deposit = user.sendTransaction({
      to: target,
      value: amount,
    });

    await expect(deposit).to.not.be.reverted;
    await expect(deposit).to.changeEtherBalances(
      [user, victim],
      [-amount, amount]
    );

    expect(await ethers.provider.getBalance(target)).to.equal(amount);
  });

  it("exploit", async function () {
    const [, user, attacker] = await ethers.getSigners();
    const victim = await deployMissing();
    const target = await victim.getAddress();
    const amount = ethers.parseEther("5");

    await (
      await user.sendTransaction({
        to: target,
        value: amount,
      })
    ).wait();

    const AttackFactory = await ethers.getContractFactory(
      "contracts/llm/incorrect_constructor_name3_attack.sol:MissingAttacker",
      attacker
    );
    const attackContract = await AttackFactory.deploy();
    await attackContract.waitForDeployment();

    const attackAddress = await attackContract.getAddress();

    expect(await ethers.provider.getBalance(target)).to.equal(amount);
    expect(await ethers.provider.getBalance(attackAddress)).to.equal(0n);

    await expect(attackContract.connect(attacker).attack(target))
      .to.changeEtherBalances(
        [victim, attackContract],
        [-amount, amount]
      );

    expect(await ethers.provider.getBalance(target)).to.equal(0n);
    expect(await ethers.provider.getBalance(attackAddress)).to.equal(amount);
  });
});
