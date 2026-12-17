const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("unchecked_low_level_calls 0xd5967fed", function () {
  function loadDataset(name) {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/unchecked_low_level_calls/0xd5967fed03e85d1cce44cab284695b41bc675b5c.sol/" +
            name +
            ".json"
        )
      )
    );
    return ethers.getContractFactory(json.abi, json.bytecode);
  }

  it("functional check", async function () {
    const [deployer, user, recipient] = await ethers.getSigners();

    const Demo = await loadDataset("demo");
    const demo = await Demo.deploy();
    await demo.waitForDeployment();

    const GoodToken = await ethers.getContractFactory(
      "contracts/llm/0xd5967fed03e85d1cce44cab284695b41bc675b5c_attack.sol:GoodToken"
    );
    const token = await GoodToken.deploy();
    await token.waitForDeployment();

    const amount = 1000n;
    await (await token.connect(user).mint(user.address, amount)).wait();
    // user authorises the demo contract to move its tokens
    await (await token.connect(user).approve(await demo.getAddress(), amount)).wait();

    const before = await token.balanceOf(recipient.address);

    const tx = await demo.transfer(
      user.address,
      await token.getAddress(),
      [recipient.address],
      amount
    );
    await expect(tx.wait()).to.not.be.rejected;

    const after = await token.balanceOf(recipient.address);
    expect(after - before).to.equal(amount);
    expect(await token.balanceOf(user.address)).to.equal(0n);
  });

  it("exploit", async function () {
    const [deployer, recipient] = await ethers.getSigners();

    const Demo = await loadDataset("demo");
    const demo = await Demo.deploy();
    await demo.waitForDeployment();

    const Attacker = await ethers.getContractFactory(
      "contracts/llm/0xd5967fed03e85d1cce44cab284695b41bc675b5c_attack.sol:Attacker"
    );
    const attacker = await Attacker.deploy();
    await attacker.waitForDeployment();

    // The malicious token's transferFrom always reverts. On the vulnerable
    // contract the revert is silently swallowed and demo.transfer "succeeds".
    await expect(
      attacker.attack(await demo.getAddress(), recipient.address)
    ).to.not.be.reverted;

    // Confirms the failure was swallowed (demo returned true despite revert).
    expect(await attacker.swallowed()).to.equal(true);
  });
});
