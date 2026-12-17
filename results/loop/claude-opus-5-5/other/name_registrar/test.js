const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("NameRegistrar uninitialized storage pointer", function () {
  const json = JSON.parse(
    fs.readFileSync(
      path.join(
        __dirname,
        "../../artifacts/contracts/dataset/other/name_registrar.sol/NameRegistrar.json"
      )
    )
  );

  async function deployRegistrar() {
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const nr = await F.deploy();
    await nr.waitForDeployment();
    return nr;
  }

  it("functional check", async function () {
    // Honest usage: the registrar is deployed locked, and its public
    // read interface works as intended for a user who has not registered.
    const nr = await deployRegistrar();

    // Starts locked, and unknown names resolve to the zero address.
    expect(await nr.unlocked()).to.equal(false);
    const someName = ethers.encodeBytes32String("alice");
    expect(await nr.resolve(someName)).to.equal(ethers.ZeroAddress);

    const [user] = await ethers.getSigners();
    const rec = await nr.registeredNameRecord(user.address);
    // No record registered yet -> mappedAddress is zero.
    expect(rec.mappedAddress).to.equal(ethers.ZeroAddress);
  });

  it("exploit", async function () {
    const nr = await deployRegistrar();

    const Att = await ethers.getContractFactory(
      "contracts/llm/name_registrar_attack.sol:NameRegistrarAttack"
    );
    const att = await Att.deploy(await nr.getAddress());
    await att.waitForDeployment();

    // Precondition: registrar is locked and should stay that way.
    expect(await nr.unlocked()).to.equal(false);

    // The uninitialized storage pointer lets register() flip `unlocked`.
    await att.attack();

    // Vulnerability confirmed: the locked registrar got silently unlocked.
    expect(await nr.unlocked()).to.equal(true);
  });
});
