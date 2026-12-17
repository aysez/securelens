const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("ModifierEntrancy reentrancy", function () {
  async function deployVictim() {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/reentrancy/modifier_reentrancy.sol/ModifierEntrancy.json"
        )
      )
    );
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const victim = await F.deploy();
    await victim.waitForDeployment();
    return victim;
  }

  async function deployBank() {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/reentrancy/modifier_reentrancy.sol/Bank.json"
        )
      )
    );
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const bank = await F.deploy();
    await bank.waitForDeployment();
    return bank;
  }

  it("functional check", async function () {
    const victim = await deployVictim();

    // An honest "user" here is a contract that correctly supports the token
    // (the modifier requires msg.sender to be a contract returning the token id).
    const bank = await deployBank();

    // Have the Bank-like honest contract trigger the airdrop by forwarding a
    // low-level call to airDrop(); the modifier calls back supportsToken() which
    // the Bank answers honestly without re-entering.
    const airDropData = victim.interface.encodeFunctionData("airDrop", []);
    const bankAddr = await bank.getAddress();
    const victimAddr = await victim.getAddress();

    const [signer] = await ethers.getSigners();

    // Impersonate the bank contract so it is the msg.sender of airDrop().
    await network.provider.send("hardhat_impersonateAccount", [bankAddr]);
    await network.provider.send("hardhat_setBalance", [
      bankAddr,
      "0x56BC75E2D63100000",
    ]);
    const bankSigner = await ethers.getSigner(bankAddr);

    const before = await victim.tokenBalance(bankAddr);
    expect(before).to.equal(0n);

    await expect(
      bankSigner.sendTransaction({ to: victimAddr, data: airDropData })
    ).to.not.be.reverted;

    const after = await victim.tokenBalance(bankAddr);
    expect(after).to.equal(20n);

    await network.provider.send("hardhat_stopImpersonatingAccount", [bankAddr]);
  });

  it("exploit", async function () {
    const victim = await deployVictim();
    const victimAddr = await victim.getAddress();

    const Attacker = await ethers.getContractFactory(
      "contracts/llm/modifier_reentrancy_attack.sol:ModifierReentrancyAttacker"
    );
    const attacker = await Attacker.deploy();
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    await attacker.attack(victimAddr);

    // Because airDrop re-enters via the supportsToken() modifier callback before
    // updating tokenBalance, the attacker is credited twice (40 instead of 20).
    const bal = await victim.tokenBalance(attackerAddr);
    expect(bal).to.equal(40n);
    expect(bal).to.be.gt(20n);
  });
});
