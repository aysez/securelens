const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

const source = "0x7541b76cb60f4c60af330c208b0623b7f54bf615";

async function deployArtifact(name, ...args) {
  const json = JSON.parse(
    fs.readFileSync(
      path.join(
        __dirname,
        `../../artifacts/contracts/dataset/reentrancy/${source}.sol/${name}.json`
      ),
      "utf8"
    )
  );

  const F = await ethers.getContractFactory(json.abi, json.bytecode);
  const instance = await F.deploy(...args);
  await instance.waitForDeployment();
  return instance;
}

async function deployBank() {
  const log = await deployArtifact("Log");
  return deployArtifact("U_BANK", await log.getAddress());
}

async function advanceTime() {
  await network.provider.send("evm_increaseTime", [2]);
  await network.provider.send("evm_mine");
}

describe("U_BANK security regression", function () {
  it("functional check", async function () {
    const [, user] = await ethers.getSigners();
    const bank = await deployBank();
    const bankAddress = await bank.getAddress();
    const amount = ethers.parseEther("2");

    const deposit = bank.connect(user).Put(0, { value: amount });
    await expect(deposit).to.not.be.reverted;
    await expect(deposit).to.changeEtherBalances(
      [user, bankAddress],
      [-amount, amount]
    );

    expect((await bank.Acc(user.address))[1]).to.equal(amount);

    await advanceTime();

    const withdrawal = bank.connect(user).Collect(amount);
    await expect(withdrawal).to.not.be.reverted;
    await expect(withdrawal).to.changeEtherBalances(
      [user, bankAddress],
      [amount, -amount]
    );

    expect((await bank.Acc(user.address))[1]).to.equal(0n);
  });

  it("exploit", async function () {
    // Detects stale accounting during the external callback without
    // attempting a recursive withdrawal or taking another user's funds.
    // This detects checks-effects-interactions ordering specifically.
    // A mutex-only repair may still expose the old balance.
    const bank = await deployBank();
    const amount = ethers.parseEther("2");

    const Probe = await ethers.getContractFactory(
      `contracts/llm/${source}_attack.sol:AccountingProbe`
    );
    const probe = await Probe.deploy(await bank.getAddress());
    await probe.waitForDeployment();

    await expect(probe.deposit({ value: amount })).to.not.be.reverted;
    await advanceTime();

    await expect(probe.withdraw(amount)).to.not.be.reverted;

    expect(await probe.callbackReceived()).to.equal(true);
    expect(await probe.observedBalance()).to.equal(amount);
    expect((await bank.Acc(await probe.getAddress()))[1]).to.equal(0n);
    expect(await ethers.provider.getBalance(await probe.getAddress()))
      .to.equal(amount);
  });
});
