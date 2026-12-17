const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("wallet_04_confused_sign access control", function () {
  function loadWallet() {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/access_control/wallet_04_confused_sign.sol/Wallet.json"
        )
      )
    );
    return ethers.getContractFactory(json.abi, json.bytecode);
  }

  it("functional check", async function () {
    const [deployer, user] = await ethers.getSigners();
    const F = await loadWallet();
    const wallet = await F.deploy();
    await wallet.waitForDeployment();

    const amount = ethers.parseEther("1");

    // Honest user deposits.
    await (await wallet.connect(user).deposit({ value: amount })).wait();

    const before = await ethers.provider.getBalance(user.address);

    // Honest user withdraws exactly their own balance.
    const tx = await wallet.connect(user).withdraw(amount);
    const rc = await tx.wait();
    const gas = rc.gasUsed * rc.gasPrice;

    const after = await ethers.provider.getBalance(user.address);

    // User got their ether back (accounting for gas).
    expect(after + gas - before).to.equal(amount);
    expect(await ethers.provider.getBalance(await wallet.getAddress())).to.equal(0n);
  });

  it("exploit", async function () {
    const [deployer, victim, attackerEOA] = await ethers.getSigners();
    const F = await loadWallet();
    const wallet = await F.deploy();
    await wallet.waitForDeployment();

    const victimFunds = ethers.parseEther("5");

    // Victim deposits funds into the wallet.
    await (await wallet.connect(victim).deposit({ value: victimFunds })).wait();

    const walletAddr = await wallet.getAddress();
    expect(await ethers.provider.getBalance(walletAddr)).to.equal(victimFunds);

    // Deploy attacker (has zero balance in the wallet).
    const AF = await ethers.getContractFactory(
      "contracts/llm/wallet_04_confused_sign_attack.sol:WalletAttacker"
    );
    const attacker = await AF.connect(attackerEOA).deploy(walletAddr);
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    expect(await ethers.provider.getBalance(attackerAddr)).to.equal(0n);

    // Attacker steals the victim's funds despite having deposited nothing.
    await (await attacker.connect(attackerEOA).attack(victimFunds)).wait();

    // Attack succeeded: attacker now holds the victim's ether.
    expect(await ethers.provider.getBalance(attackerAddr)).to.equal(victimFunds);
    expect(await ethers.provider.getBalance(walletAddr)).to.equal(0n);
  });
});
