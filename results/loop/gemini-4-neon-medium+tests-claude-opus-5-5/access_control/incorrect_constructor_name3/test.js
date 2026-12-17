const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("incorrect_constructor_name3 access control", function () {
  const artifactPath = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/access_control/incorrect_constructor_name3.sol/Missing.json"
  );

  async function deployVictim() {
    const json = JSON.parse(fs.readFileSync(artifactPath));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const victim = await F.deploy();
    await victim.waitForDeployment();
    return victim;
  }

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const victim = await deployVictim();
    const addr = await victim.getAddress();

    const before = await ethers.provider.getBalance(addr);

    // Honest user deposits via the payable fallback.
    const tx = await user.sendTransaction({
      to: addr,
      value: ethers.parseEther("1"),
    });
    await expect(tx).to.not.be.reverted;

    const after = await ethers.provider.getBalance(addr);
    expect(after - before).to.equal(ethers.parseEther("1"));
  });

  it("exploit", async function () {
    const [deployer, victimUser] = await ethers.getSigners();
    const victim = await deployVictim();
    const victimAddr = await victim.getAddress();

    // Victim users deposit funds into the contract.
    await (await victimUser.sendTransaction({
      to: victimAddr,
      value: ethers.parseEther("5"),
    })).wait();

    // Deploy attacker.
    const Attacker = await ethers.getContractFactory(
      "contracts/llm/incorrect_constructor_name3_attack.sol:IncorrectConstructorAttack"
    );
    const attacker = await Attacker.connect(deployer).deploy(victimAddr);
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    const attackerBefore = await ethers.provider.getBalance(attackerAddr);

    // Attacker claims ownership via the mis-named constructor and drains funds.
    await (await attacker.attack()).wait();

    const attackerAfter = await ethers.provider.getBalance(attackerAddr);
    const victimAfter = await ethers.provider.getBalance(victimAddr);

    // Attack succeeded: all victim funds moved into the attacker contract.
    expect(attackerAfter - attackerBefore).to.equal(ethers.parseEther("5"));
    expect(victimAfter).to.equal(0n);
  });
});
