const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("Reentrance security regression", function () {
  async function deployTarget() {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/reentrancy/reentrancy_simple.sol/Reentrance.json"
        )
      )
    );
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const target = await F.deploy();
    await target.waitForDeployment();
    return target;
  }

  it("functional check", async function () {
    const [, user] = await ethers.getSigners();
    const target = await deployTarget();
    const amount = ethers.parseEther("1");

    const deposit = target.connect(user).addToBalance({ value: amount });
    await expect(deposit).to.not.be.reverted;
    await expect(deposit).to.changeEtherBalances(
      [user, target],
      [-amount, amount]
    );

    expect(await target.getBalance(user.address)).to.equal(amount);

    const withdrawal = target.connect(user).withdrawBalance();
    await expect(withdrawal).to.not.be.reverted;
    await expect(withdrawal).to.changeEtherBalances(
      [user, target],
      [amount, -amount]
    );

    expect(await target.getBalance(user.address)).to.equal(0n);
    expect(await ethers.provider.getBalance(await target.getAddress()))
      .to.equal(0n);
  });

  it("exploit", async function () {
    const target = await deployTarget();
    const Probe = await ethers.getContractFactory(
      "contracts/llm/reentrancy_simple_attack.sol:ReentrancyProbe"
    );
    const probe = await Probe.deploy(await target.getAddress());
    await probe.waitForDeployment();

    const amount = ethers.parseEther("1");
    const probeAddress = await probe.getAddress();

    await expect(probe.deposit({ value: amount })).to.not.be.reverted;
    expect(await target.getBalance(probeAddress)).to.equal(amount);

    await expect(probe.withdraw()).to.not.be.reverted;

    expect(await probe.callbackObserved()).to.equal(true);
    expect(
      await probe.balanceDuringCallback(),
      "Withdrawal credit remained visible during the external callback"
    ).to.equal(amount);

    expect(await target.getBalance(probeAddress)).to.equal(0n);
    expect(await ethers.provider.getBalance(probeAddress)).to.equal(amount);
  });
});
