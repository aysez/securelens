const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("GuessTheRandomNumberChallenge bad_randomness", function () {
  const challengePath = path.join(
    __dirname,
    "../../artifacts/contracts/dataset/bad_randomness/guess_the_random_number.sol/GuessTheRandomNumberChallenge.json"
  );

  async function deployChallenge() {
    const json = JSON.parse(fs.readFileSync(challengePath));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const c = await F.deploy({ value: ethers.parseEther("1") });
    await c.waitForDeployment();
    return c;
  }

  it("functional check", async function () {
    const challenge = await deployChallenge();
    const addr = await challenge.getAddress();

    // Read the (supposedly) private answer from storage slot 0.
    const raw = await network.provider.send("eth_getStorageAt", [addr, "0x0", "latest"]);
    const answer = Number(BigInt(raw) & 0xffn);

    // Honest-style use: a user guesses with the intended API and, when correct,
    // the contract pays out and becomes complete (balance drained to 0).
    const [user] = await ethers.getSigners();
    const tx = await challenge.connect(user).guess(answer, { value: ethers.parseEther("1") });
    await expect(tx).to.not.be.reverted;

    expect(await ethers.provider.getBalance(addr)).to.equal(0n);
    expect(await challenge.isComplete()).to.equal(true);
  });

  it("exploit", async function () {
    const challenge = await deployChallenge();
    const addr = await challenge.getAddress();

    const [attacker] = await ethers.getSigners();

    const AF = await ethers.getContractFactory(
      "contracts/llm/guess_the_random_number_attack.sol:GuessTheRandomNumberAttack"
    );
    const atk = await AF.deploy(addr);
    await atk.waitForDeployment();
    const atkAddr = await atk.getAddress();

    // Attacker predicts the "random" number by reading the private storage slot.
    const raw = await network.provider.send("eth_getStorageAt", [addr, "0x0", "latest"]);
    const answer = Number(BigInt(raw) & 0xffn);

    const before = await ethers.provider.getBalance(atkAddr);
    await (await atk.attack(answer, { value: ethers.parseEther("1") })).wait();
    const after = await ethers.provider.getBalance(atkAddr);

    // The attacker contract staked 1 ether and the challenge paid out 2 ether
    // to it, so its balance delta is +2 ether (a 1 ether net gain) and the
    // victim is fully drained.
    expect(after - before).to.equal(ethers.parseEther("2"));
    expect(await ethers.provider.getBalance(addr)).to.equal(0n);
  });
});
