const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("wallet_02_refund_nosub access control", function () {
  function loadWalletFactory() {
    const json = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/dataset/access_control/wallet_02_refund_nosub.sol/Wallet.json"
        )
      )
    );
    return ethers.getContractFactory(json.abi, json.bytecode);
  }

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const F = await loadWalletFactory();
    const wallet = await F.deploy();
    await wallet.waitForDeployment();

    const amount = ethers.parseEther("1");

    await (await wallet.connect(user).deposit({ value: amount })).wait();

    const walletAddr = await wallet.getAddress();
    expect(await ethers.provider.getBalance(walletAddr)).to.equal(amount);

    const before = await ethers.provider.getBalance(user.address);
    const tx = await wallet.connect(user).withdraw(amount);
    const rcpt = await tx.wait();
    const gas = rcpt.gasUsed * rcpt.gasPrice;
    const after = await ethers.provider.getBalance(user.address);

    expect(after).to.equal(before + amount - gas);
    expect(await ethers.provider.getBalance(walletAddr)).to.equal(0n);
  });

  it("exploit", async function () {
    const [deployer, victim, attackerEOA] = await ethers.getSigners();

    const F = await loadWalletFactory();
    const wallet = await F.deploy();
    await wallet.waitForDeployment();
    const walletAddr = await wallet.getAddress();

    // Victim deposits funds into the shared wallet.
    const victimAmount = ethers.parseEther("5");
    await (await wallet.connect(victim).deposit({ value: victimAmount })).wait();

    // Deploy attacker contract.
    const AF = await ethers.getContractFactory(
      "contracts/llm/wallet_02_refund_nosub_attack.sol:WalletAttacker"
    );
    const attacker = await AF.connect(attackerEOA).deploy(walletAddr);
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    // Attacker deposits a small amount and repeatedly calls refund().
    const stake = ethers.parseEther("1");
    await (await attacker.connect(attackerEOA).attack(5, { value: stake })).wait();

    const attackerBal = await ethers.provider.getBalance(attackerAddr);

    // Attacker drained more than it staked.
    expect(attackerBal).to.be.greaterThan(stake);

    // Victim's funds were stolen.
    expect(await ethers.provider.getBalance(walletAddr)).to.be.lessThan(victimAmount);
  });
});
