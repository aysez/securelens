const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("NameRegistrar security regression", function () {
  let registrar, harness, user;

  beforeEach(async function () {
    [, user] = await ethers.getSigners();

    const Registrar = await ethers.getContractFactory("NameRegistrar");
    registrar = await Registrar.deploy();
    await registrar.waitForDeployment();

    const Harness = await ethers.getContractFactory("RegistrarHarness");
    harness = await Harness.deploy();
    await harness.waitForDeployment();
  });

  it("functional check", async function () {
    expect(await registrar.unlocked()).to.equal(false);
    expect(await registrar.resolve(ethers.ZeroHash))
      .to.equal(ethers.ZeroAddress);
  });

  it("rejects registration while locked and preserves state", async function () {
    const name = ethers.encodeBytes32String("example");
    const harnessAddress = await harness.getAddress();

    await expect(
      harness.connect(user).register(
        await registrar.getAddress(),
        name,
        user.address
      )
    ).to.be.reverted;

    expect(await registrar.unlocked()).to.equal(false);
    expect(await registrar.resolve(name)).to.equal(ethers.ZeroAddress);

    const record = await registrar.registeredNameRecord(harnessAddress);
    expect(record[0]).to.equal(ethers.ZeroHash);
    expect(record[1]).to.equal(ethers.ZeroAddress);
  });

  // This checks defensive behavior only. It does not demonstrate
  // successful exploitation of the original contract.
});
