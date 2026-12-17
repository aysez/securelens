const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("unchecked_low_level_calls airdrop", function () {
  const airdropJson = JSON.parse(
    fs.readFileSync(
      path.join(
        __dirname,
        "../../artifacts/contracts/dataset/unchecked_low_level_calls/0x4051334adc52057aca763453820cb0e045076ef3.sol/airdrop.json"
      )
    )
  );

  async function deployAirdrop() {
    const F = await ethers.getContractFactory(airdropJson.abi, airdropJson.bytecode);
    const c = await F.deploy();
    await c.waitForDeployment();
    return c;
  }

  async function deployToken() {
    const F = await ethers.getContractFactory(
      "contracts/llm/0x4051334adc52057aca763453820cb0e045076ef3_attack.sol:MockToken"
    );
    const c = await F.deploy();
    await c.waitForDeployment();
    return c;
  }

  it("functional check", async function () {
    const [user, recipient] = await ethers.getSigners();

    const drop = await deployAirdrop();
    const token = await deployToken();

    // Honest user mints tokens and approves the airdrop to move them.
    await (await token.connect(user).mint(user.address, 1000n)).wait();
    await (await token.connect(user).approve(await drop.getAddress(), 1000n)).wait();

    const before = await token.balanceOf(recipient.address);

    const tx = await drop
      .connect(user)
      .transfer(user.address, await token.getAddress(), [recipient.address], 100n);
    await tx.wait();

    const after = await token.balanceOf(recipient.address);

    expect(after - before).to.equal(100n);
    expect(await token.balanceOf(user.address)).to.equal(900n);
  });

  it("exploit", async function () {
    const [, , victimRecipient] = await ethers.getSigners();

    const drop = await deployAirdrop();
    const token = await deployToken();

    const AF = await ethers.getContractFactory(
      "contracts/llm/0x4051334adc52057aca763453820cb0e045076ef3_attack.sol:Attacker"
    );
    const attacker = await AF.deploy(await drop.getAddress());
    await attacker.waitForDeployment();

    const tokenAddr = await token.getAddress();

    // Attacker owns no tokens and set no allowance. The inner transferFrom
    // must fail. On the vulnerable contract the failure is swallowed and
    // transfer() still returns true; on a fixed contract this reverts.
    const reported = await attacker.attack.staticCall(tokenAddr, victimRecipient.address);
    await (await attacker.attack(tokenAddr, victimRecipient.address)).wait();

    // Vulnerability demonstrated: airdrop claims success...
    expect(reported).to.equal(true);
    // ...even though no tokens were actually moved.
    expect(await token.balanceOf(victimRecipient.address)).to.equal(0n);
  });
});
