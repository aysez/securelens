const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("Wallet", function () {
  let wallet, attacker, owner, user;

  async function deploy(name) {
    const factory = await ethers.getContractFactory(name);
    const contract = await factory.deploy();
    if (contract.waitForDeployment) {
      await contract.waitForDeployment();
    } else {
      await contract.deployed();
    }
    return contract;
  }

  async function readLength() {
    const address = wallet.target || wallet.address;
    const value = await ethers.provider.send("eth_getStorageAt", [
      address,
      "0x0",
      "latest"
    ]);
    return BigInt(value);
  }

  beforeEach(async function () {
    [owner, user] = await ethers.getSigners();
    wallet = await deploy("Wallet");
    attacker = await deploy("Attacker");
  });

  it("functional check", async function () {
    expect(await readLength()).to.equal(0n);

    await (await wallet.PushBonusCode(42)).wait();
    expect(await readLength()).to.equal(1n);

    await (await wallet.UpdateBonusCodeAt(0, 99)).wait();
    expect(await readLength()).to.equal(1n);

    await (await wallet.PopBonusCode()).wait();
    expect(await readLength()).to.equal(0n);
  });

  it("exploit", async function () {
    expect(await readLength()).to.equal(0n);

    const address = wallet.target || wallet.address;
    await (await attacker.connect(user).attack(address)).wait();

    // Confirm that popping an empty array causes unsigned underflow.
    expect(await readLength()).to.equal((1n << 256n) - 1n);
  });
});
