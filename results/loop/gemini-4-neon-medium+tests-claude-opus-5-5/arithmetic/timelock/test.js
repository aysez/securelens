const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("TimeLock arithmetic vulnerability", function () {
  function loadFromFile(contractName) {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/arithmetic/timelock.sol/" +
            contractName +
            ".json"
        )
      )
    );
    return ethers.getContractFactory(json.abi, json.bytecode);
  }

  it("functional check", async function () {
    const [owner, user] = await ethers.getSigners();

    const F = await loadFromFile("TimeLock");
    const timelock = await F.deploy();
    await timelock.waitForDeployment();

    const depositAmount = ethers.parseEther("1");

    // Honest user deposits
    await (
      await timelock.connect(user).deposit({ value: depositAmount })
    ).wait();

    expect(await timelock.balances(user.address)).to.equal(depositAmount);

    // Advance time beyond the 1 week lock
    await network.provider.send("evm_increaseTime", [7 * 24 * 60 * 60 + 1]);
    await network.provider.send("evm_mine", []);

    const before = await ethers.provider.getBalance(user.address);
    const tx = await timelock.connect(user).withdraw();
    const rc = await tx.wait();
    const gas = rc.gasUsed * rc.gasPrice;
    const after = await ethers.provider.getBalance(user.address);

    // User got their funds back
    expect(after + gas - before).to.equal(depositAmount);
    expect(await timelock.balances(user.address)).to.equal(0n);
  });

  it("exploit", async function () {
    const [owner, attacker] = await ethers.getSigners();

    const F = await loadFromFile("TimeLock");
    const timelock = await F.deploy();
    await timelock.waitForDeployment();

    const AttackerF = await ethers.getContractFactory(
      "contracts/llm/timelock_attack.sol:TimeLockAttacker"
    );
    const atk = await AttackerF.connect(attacker).deploy(
      await timelock.getAddress()
    );
    await atk.waitForDeployment();

    const amount = ethers.parseEther("1");

    // Attack deposits and immediately withdraws by overflowing lockTime,
    // without any time passing (lock should still be active).
    await (await atk.connect(attacker).attack({ value: amount })).wait();

    // The attacker contract should have received the funds back immediately,
    // bypassing the 1 week time lock.
    const atkBalance = await ethers.provider.getBalance(await atk.getAddress());
    expect(atkBalance).to.equal(amount);

    // And the TimeLock no longer holds the funds.
    const lockBalance = await ethers.provider.getBalance(
      await timelock.getAddress()
    );
    expect(lockBalance).to.equal(0n);
  });
});
