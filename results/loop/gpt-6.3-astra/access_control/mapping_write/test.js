const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("Map", function () {
  let map;
  let attacker;

  beforeEach(async function () {
    const Map = await ethers.getContractFactory("Map");
    map = await Map.deploy();

    if (map.waitForDeployment) {
      await map.waitForDeployment();
    } else {
      await map.deployed();
    }

    const Attacker = await ethers.getContractFactory("Attacker");
    attacker = await Attacker.deploy(
      map.getAddress ? await map.getAddress() : map.address
    );

    if (attacker.waitForDeployment) {
      await attacker.waitForDeployment();
    } else {
      await attacker.deployed();
    }
  });

  it("functional check", async function () {
    await (await map.set(0, 42)).wait();
    await (await map.set(5, 123)).wait();

    expect((await map.get(0)).toString()).to.equal("42");
    expect((await map.get(5)).toString()).to.equal("123");

    await (await map.set(0, 99)).wait();
    expect((await map.get(0)).toString()).to.equal("99");
    expect((await map.get(5)).toString()).to.equal("123");
  });

  it("ownership invariant", async function () {
    const originalOwner = await map.owner();

    for (const key of [0, 1, 10, 1000, 65535]) {
      await (await attacker.write(key, 12345)).wait();
      expect(await map.owner()).to.equal(originalOwner);
    }
  });

  // This defensive invariant test does not reproduce an ownership
  // takeover or establish that the original vulnerability is exploitable.
});
