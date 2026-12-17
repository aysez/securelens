const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

// Re-implements shuffle(): secretNumber = uint8(sha3(now, blockhash(number-1))) % 20 + 1
// evaluated for the block `bn` in which the (re)shuffle happened.
//   now                     -> block.timestamp (uint256, 32 bytes)
//   blockhash(number-1)     -> parentHash of block `bn` (bytes32, 32 bytes)
//   uint8(...)              -> lowest byte of the keccak256 hash
async function secretAt(bn) {
  const b = await ethers.provider.getBlock(bn);
  const packed = ethers.solidityPacked(
    ["uint256", "bytes32"],
    [BigInt(b.timestamp), b.parentHash]
  );
  const h = ethers.keccak256(packed);
  const lastByte = parseInt(h.slice(-2), 16);
  return (lastByte % 20) + 1;
}

describe("CryptoRoulette uninitialized-storage-pointer honeypot", function () {
  let owner, user;
  let roulette, addr, D;

  beforeEach(async function () {
    [owner, user] = await ethers.getSigners();

    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/other/crypto_roulette.sol/CryptoRoulette.json"
        )
      )
    );
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    roulette = await F.deploy();
    await roulette.waitForDeployment();

    const drc = await roulette.deploymentTransaction().wait();
    D = drc.blockNumber; // block where the constructor's shuffle() ran
    addr = await roulette.getAddress();

    // Give the contract a pot so winning is actually profitable.
    await owner.sendTransaction({ to: addr, value: ethers.parseEther("1") });
  });

  it("functional check", async function () {
    // Honest user places a normal bet. Pick a number guaranteed NOT to equal the
    // current secret so the outcome is deterministic (a losing bet is still a
    // perfectly valid, intended use of play()).
    const s = await secretAt(D);
    const num = (s % 10) + 1; // in 1..10 and != s when s <= 10

    const before = await ethers.provider.getBalance(addr);
    await expect(
      roulette.connect(user).play(num, { value: ethers.parseEther("0.1") })
    ).to.not.be.reverted;
    const after = await ethers.provider.getBalance(addr);

    // Bet was accepted and the contract's balance grew by the bet amount.
    expect(after - before).to.equal(ethers.parseEther("0.1"));
  });

  it("exploit", async function () {
    // Step 1: make sure the stored secret is in the playable range (<= 10).
    // While it isn't, trigger a reshuffle with a losing bet (current secret > 10
    // means no number <= 10 can match, so the pot is preserved).
    let lastBlock = D;
    let secret = await secretAt(lastBlock);
    let guard = 0;
    while (secret > 10 && guard < 60) {
      const tx = await roulette
        .connect(owner)
        .play(1, { value: ethers.parseEther("0.1") });
      const rc = await tx.wait();
      lastBlock = rc.blockNumber;
      secret = await secretAt(lastBlock);
      guard++;
    }
    expect(secret).to.be.lte(10);

    // Step 2: deploy the attacker and feed it the provably-correct secret.
    const AF = await ethers.getContractFactory(
      "contracts/llm/crypto_roulette_attack.sol:CryptoRouletteAttacker"
    );
    const atk = await AF.connect(owner).deploy(addr, {
      value: ethers.parseEther("1"),
    });
    await atk.waitForDeployment();
    const atkAddr = await atk.getAddress();

    const potBefore = await ethers.provider.getBalance(addr);
    const preBal = await ethers.provider.getBalance(atkAddr);

    // A CORRECT guess is submitted. On a fixed contract this wins the whole pot.
    await atk.connect(owner).attack(secret);

    const postBal = await ethers.provider.getBalance(atkAddr);
    const potAfter = await ethers.provider.getBalance(addr);
    const wonFlag = await atk.won();

    // Vulnerable behaviour (honeypot): the uninitialized storage pointer
    // overwrites secretNumber before the comparison, so the correct guess loses.
    // The player (victim) is robbed of its bet and the contract keeps it.
    //
    // These assertions PASS on the vulnerable contract and FAIL once the
    // uninitialized storage pointer is fixed (where the correct guess wins).
    expect(wonFlag).to.equal(false);
    expect(postBal).to.be.lt(preBal); // attacker lost its 0.1 ETH bet
    expect(potAfter).to.be.gt(potBefore); // contract swallowed the correct bet
  });
});
