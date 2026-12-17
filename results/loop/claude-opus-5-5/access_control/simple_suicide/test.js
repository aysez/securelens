const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("SimpleSuicide access control", function () {
  async function deployVictim() {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/access_control/simple_suicide.sol/SimpleSuicide.json"
        )
      )
    );
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const c = await F.deploy();
    await c.waitForDeployment();
    return c;
  }

  it("functional check", async function () {
    const victim = await deployVictim();
    const addr = await victim.getAddress();

    // The contract should be a live, deployed contract with code present.
    const code = await ethers.provider.getCode(addr);
    expect(code).to.not.equal("0x");
    expect(code.length).to.be.greaterThan(2);
  });

  it("exploit", async function () {
    const [deployer, attackerEOA] = await ethers.getSigners();
    const victim = await deployVictim();
    const victimAddr = await victim.getAddress();

    // Sanity: victim has code before the attack.
    const codeBefore = await ethers.provider.getCode(victimAddr);
    expect(codeBefore).to.not.equal("0x");

    const Attacker = await ethers.getContractFactory(
      "contracts/llm/simple_suicide_attack.sol:SimpleSuicideAttacker",
      attackerEOA
    );
    const attacker = await Attacker.deploy();
    await attacker.waitForDeployment();

    // A non-owner attacker destroys the victim contract.
    const tx = await attacker.attack(victimAddr);
    await tx.wait();

    // Exploit succeeded: the victim contract has been self-destructed.
    const codeAfter = await ethers.provider.getCode(victimAddr);
    expect(codeAfter).to.equal("0x");
  });
});
