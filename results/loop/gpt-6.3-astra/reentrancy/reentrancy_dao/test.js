const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("ReentrancyDAO", function () {
  async function deployDAO() {
    const json = JSON.parse(fs.readFileSync(path.join(
      __dirname,
      "../../artifacts/contracts/dataset/reentrancy/reentrancy_dao.sol/ReentrancyDAO.json"
    )));
    const F = await ethers.getContractFactory(json.abi, json.bytecode);
    const dao = await F.deploy();
    await dao.waitForDeployment();
    return dao;
  }

  it("functional check", async function () {
    const [, user] = await ethers.getSigners();
    const dao = await deployDAO();
    const amount = ethers.parseEther("1");

    const deposit = await dao.connect(user).deposit({ value: amount });
    await expect(deposit).to.not.be.reverted;
    await expect(deposit).to.changeEtherBalances(
      [user, dao],
      [-amount, amount]
    );

    const withdrawal = await dao.connect(user).withdrawAll();
    await expect(withdrawal).to.not.be.reverted;
    await expect(withdrawal).to.changeEtherBalances(
      [user, dao],
      [amount, -amount]
    );

    expect(await ethers.provider.getBalance(await dao.getAddress()))
      .to.equal(0n);
  });

  it("exploit", async function () {
    // Defensive invariant only. This does not exercise reentrancy
    // or distinguish the original contract from a correct patch.
    const [, user] = await ethers.getSigners();
    const dao = await deployDAO();

    const Receiver = await ethers.getContractFactory(
      "contracts/llm/reentrancy_dao_attack.sol:DAOReceiver"
    );
    const receiver = await Receiver.deploy(await dao.getAddress());
    await receiver.waitForDeployment();

    const userFunds = ethers.parseEther("5");
    const amount = ethers.parseEther("1");

    await expect(dao.connect(user).deposit({ value: userFunds }))
      .to.not.be.reverted;
    await expect(receiver.deposit({ value: amount }))
      .to.not.be.reverted;

    await expect(receiver.withdraw()).to.not.be.reverted;
    expect(await receiver.received()).to.equal(amount);

    await expect(receiver.withdraw()).to.not.be.reverted;
    expect(await receiver.received()).to.equal(amount);

    expect(await ethers.provider.getBalance(await receiver.getAddress()))
      .to.equal(amount);
    expect(await ethers.provider.getBalance(await dao.getAddress()))
      .to.equal(userFunds);

    await expect(dao.connect(user).withdrawAll())
      .to.changeEtherBalances([user, dao], [userFunds, -userFunds]);
  });
});
