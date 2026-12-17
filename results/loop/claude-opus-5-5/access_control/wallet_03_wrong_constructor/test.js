const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("wallet_03_wrong_constructor", function () {
  async function deployWallet() {
    const json = JSON.parse(fs.readFileSync(path.join(__dirname, "../../artifacts/contracts/dataset/access_control/wallet_03_wrong_constructor.sol/Wallet.json")));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const wallet = await F.deploy();
    await wallet.waitForDeployment();
    return wallet;
  }

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const wallet = await deployWallet();

    const amount = ethers.parseEther("1");
    await (await wallet.connect(user).deposit({ value: amount })).wait();

    const before = await ethers.provider.getBalance(user.address);
    const tx = await wallet.connect(user).withdraw(amount);
    const rcpt = await tx.wait();
    const gas = rcpt.gasUsed * rcpt.gasPrice;
    const after = await ethers.provider.getBalance(user.address);

    expect(after).to.equal(before + amount - gas);
    expect(await ethers.provider.getBalance(await wallet.getAddress())).to.equal(0n);
  });

  it("exploit", async function () {
    const [owner, victim, attackerEOA] = await ethers.getSigners();
    const wallet = await deployWallet();

    // Victim deposits funds into the wallet.
    const victimAmount = ethers.parseEther("5");
    await (await wallet.connect(victim).deposit({ value: victimAmount })).wait();

    const walletAddr = await wallet.getAddress();
    expect(await ethers.provider.getBalance(walletAddr)).to.equal(victimAmount);

    // Deploy attacker which hijacks the uninitialized "creator" role.
    const AttackerF = await ethers.getContractFactory("contracts/llm/wallet_03_wrong_constructor_attack.sol:WalletAttacker");
    const attacker = await AttackerF.connect(attackerEOA).deploy(walletAddr);
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    await (await attacker.connect(attackerEOA).attack()).wait();

    // Victim's funds have been stolen into the attacker contract.
    expect(await ethers.provider.getBalance(attackerAddr)).to.equal(victimAmount);
    expect(await ethers.provider.getBalance(walletAddr)).to.equal(0n);
  });
});
