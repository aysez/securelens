const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers } = require("hardhat");

const ARTIFACT = path.join(
  __dirname,
  "../../artifacts/contracts/dataset/unchecked_low_level_calls/0x4b71ad9c1a84b9b643aa54fdd66e2dec96e8b152.sol/airPort.json"
);

const ATTACK_SRC = "contracts/llm/0x4b71ad9c1a84b9b643aa54fdd66e2dec96e8b152_attack.sol";

describe("airPort unchecked_low_level_calls", function () {
  let airPort, airPortAddr;
  let signers, user, recipient;

  const V = 1000n;

  beforeEach(async function () {
    signers = await ethers.getSigners();
    user = signers[0];
    recipient = signers[1];

    const json = JSON.parse(fs.readFileSync(ARTIFACT));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    airPort = await F.deploy();
    await airPort.waitForDeployment();
    airPortAddr = await airPort.getAddress();
  });

  it("functional check", async function () {
    const GoodF = await ethers.getContractFactory(`${ATTACK_SRC}:GoodToken`);
    const token = await GoodF.deploy();
    await token.waitForDeployment();
    const tokenAddr = await token.getAddress();

    await (await token.mint(user.address, V)).wait();
    await (await token.connect(user).approve(airPortAddr, V)).wait();

    await expect(
      airPort.connect(user).transfer(user.address, tokenAddr, [recipient.address], V)
    ).to.not.be.reverted;

    expect(await token.balanceOf(recipient.address)).to.equal(V);
    expect(await token.balanceOf(user.address)).to.equal(0n);
  });

  it("exploit", async function () {
    const GoodF = await ethers.getContractFactory(`${ATTACK_SRC}:GoodToken`);
    const token = await GoodF.deploy();
    await token.waitForDeployment();
    const tokenAddr = await token.getAddress();

    const AttackerF = await ethers.getContractFactory(`${ATTACK_SRC}:Attacker`);
    const attacker = await AttackerF.deploy(airPortAddr);
    await attacker.waitForDeployment();

    // On the vulnerable contract the inner transferFrom reverts, but airPort
    // ignores the failure and returns true. On a fixed contract this reverts.
    const tx = await attacker.attack(tokenAddr, recipient.address, V);
    const rc = await tx.wait();
    expect(rc.status).to.equal(1);

    // airPort claimed success although no tokens moved.
    expect(await attacker.successes()).to.be.greaterThan(0n);
    expect(await attacker.phantomAmount()).to.equal(V);
    expect(await token.balanceOf(recipient.address)).to.equal(0n);
  });
});
