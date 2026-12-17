const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("unchecked_low_level_calls 0xa46edd6a9a93feec36576ee5048146870ea2c3ae", function () {
  const ebuJsonPath = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/unchecked_low_level_calls/0xa46edd6a9a93feec36576ee5048146870ea2c3ae.sol/EBU.json"
  );

  async function deployEBU() {
    const json = JSON.parse(fs.readFileSync(ebuJsonPath));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const ebu = await F.deploy();
    await ebu.waitForDeployment();
    return ebu;
  }

  it("functional check", async function () {
    const [deployer, user, recipient] = await ethers.getSigners();

    const ebu = await deployEBU();
    const ebuAddr = await ebu.getAddress();

    const Token = await ethers.getContractFactory(
      "contracts/llm/0xa46edd6a9a93feec36576ee5048146870ea2c3ae_attack.sol:Token"
    );
    const token = await Token.deploy();
    await token.waitForDeployment();

    // Honest user holds tokens and approves EBU to move them.
    await (await token.mint(user.address, 1000)).wait();
    await (await token.connect(user).approve(ebuAddr, 1000)).wait();

    expect(await token.balanceOf(recipient.address)).to.equal(0n);

    // Batch-distribute 1000 tokens from user to recipient via EBU.
    const tokenAddr = await token.getAddress();
    await expect(
      ebu.connect(user).transfer(user.address, tokenAddr, [recipient.address], [1000])
    ).to.not.be.reverted;

    expect(await token.balanceOf(recipient.address)).to.equal(1000n);
    expect(await token.balanceOf(user.address)).to.equal(0n);
  });

  it("exploit", async function () {
    const [deployer, user] = await ethers.getSigners();

    const ebu = await deployEBU();
    const ebuAddr = await ebu.getAddress();

    const Token = await ethers.getContractFactory(
      "contracts/llm/0xa46edd6a9a93feec36576ee5048146870ea2c3ae_attack.sol:Token"
    );
    const token = await Token.deploy();
    await token.waitForDeployment();
    const tokenAddr = await token.getAddress();

    // `user` has tokens but grants NO allowance to EBU, so transferFrom
    // will revert inside the batch call.
    await (await token.mint(user.address, 1000)).wait();

    const Attacker = await ethers.getContractFactory(
      "contracts/llm/0xa46edd6a9a93feec36576ee5048146870ea2c3ae_attack.sol:Attacker"
    );
    const attacker = await Attacker.deploy(ebuAddr);
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    // On the vulnerable contract this does NOT revert and records success.
    // On a fixed contract (checked call), EBU.transfer reverts and this
    // call reverts too, failing the test.
    await expect(attacker.attack(tokenAddr, user.address)).to.not.be.reverted;

    // Vulnerability demonstrated: transfer() reported success...
    expect(await attacker.attackSucceeded()).to.equal(true);
    // ...yet no tokens actually moved (silent failure).
    expect(await token.balanceOf(attackerAddr)).to.equal(0n);
    expect(await token.balanceOf(user.address)).to.equal(1000n);
  });
});
