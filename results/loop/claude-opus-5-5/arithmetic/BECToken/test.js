const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("BECToken arithmetic (SWC-101) regression", function () {
  const tokenJsonPath = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/arithmetic/BECToken.sol/BecToken.json"
  );

  async function deployToken() {
    const json = JSON.parse(fs.readFileSync(tokenJsonPath));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const token = await F.deploy();
    await token.waitForDeployment();
    return token;
  }

  it("functional check", async function () {
    const [owner, user] = await ethers.getSigners();
    const token = await deployToken();

    const total = await token.totalSupply();
    expect(await token.balanceOf(owner.address)).to.equal(total);

    const amount = ethers.parseUnits("1000", 18);
    const ownerBefore = await token.balanceOf(owner.address);
    const userBefore = await token.balanceOf(user.address);

    await expect(token.connect(owner).transfer(user.address, amount)).to.not.be
      .reverted;

    expect(await token.balanceOf(user.address)).to.equal(userBefore + amount);
    expect(await token.balanceOf(owner.address)).to.equal(ownerBefore - amount);

    // Honest user can move the tokens they received.
    const [, , third] = await ethers.getSigners();
    await expect(token.connect(user).transfer(third.address, amount)).to.not.be
      .reverted;
    expect(await token.balanceOf(third.address)).to.equal(amount);
    expect(await token.balanceOf(user.address)).to.equal(userBefore);
  });

  it("exploit", async function () {
    const [, other] = await ethers.getSigners();
    const token = await deployToken();
    const tokenAddr = await token.getAddress();

    const attackJson = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/llm/BECToken_attack.sol/BECToken_attack.json"
        )
      )
    );
    const AF = await ethers.getContractFactory(
      "contracts/llm/BECToken_attack.sol:BECToken_attack"
    );
    const attacker = await AF.deploy(tokenAddr);
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    // Attacker starts with nothing and never acquires tokens legitimately.
    expect(await token.balanceOf(attackerAddr)).to.equal(0n);

    // On the vulnerable contract cnt(2) * value(2^255) overflows to 0,
    // so the balance requirement is satisfied and tokens are minted from nothing.
    await expect(attacker.attack(other.address)).to.not.be.reverted;

    const stolen = await token.balanceOf(attackerAddr);

    // Attack succeeded: attacker now holds a vast amount of tokens despite
    // having deposited nothing. A correct SafeMath fix makes batchTransfer
    // revert, leaving the balance at 0 and failing this assertion.
    expect(stolen).to.equal(2n ** 255n);
    expect(stolen).to.be.greaterThan(0n);
    expect(await token.balanceOf(other.address)).to.equal(2n ** 255n);
  });
});
