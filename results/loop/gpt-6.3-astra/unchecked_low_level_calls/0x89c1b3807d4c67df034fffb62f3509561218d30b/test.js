const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("TownCrier regression tests", function () {
  let townCrier, receiver, owner, requester;

  beforeEach(async function () {
    [owner, requester] = await ethers.getSigners();

    const TownCrier = await ethers.getContractFactory("TownCrier");
    townCrier = await TownCrier.deploy();
    await townCrier.waitForDeployment();

    const Receiver = await ethers.getContractFactory("CallbackReceiver");
    receiver = await Receiver.deploy();
    await receiver.waitForDeployment();
  });

  it("functional check", async function () {
    const fee = await townCrier.MIN_FEE();
    const selector = receiver.interface.getFunction("callback").selector;

    await (
      await townCrier.connect(requester).request(
        1,
        await receiver.getAddress(),
        selector,
        0,
        [],
        { value: fee }
      )
    ).wait();

    expect(await townCrier.requestCnt()).to.equal(2n);
    expect(await townCrier.unrespondedCnt()).to.equal(1n);

    const request = await townCrier.requests(1);
    expect(request.requester).to.equal(requester.address);
    expect(request.fee).to.equal(fee);
    expect(request.callbackAddr).to.equal(await receiver.getAddress());
    expect(request.callbackFID).to.equal(selector);
  });

  it("rejects unauthorized delivery without changing request state", async function () {
    const fee = await townCrier.MIN_FEE();
    const selector = receiver.interface.getFunction("callback").selector;

    await (
      await townCrier.connect(requester).request(
        1,
        await receiver.getAddress(),
        selector,
        0,
        [],
        { value: fee }
      )
    ).wait();

    const before = await townCrier.requests(1);

    await (
      await townCrier.connect(requester).deliver(
        1,
        before.paramsHash,
        0,
        ethers.ZeroHash
      )
    ).wait();

    const after = await townCrier.requests(1);

    expect(after.fee).to.equal(before.fee);
    expect(await townCrier.unrespondedCnt()).to.equal(1n);
    expect(await receiver.received()).to.equal(false);
    expect(await townCrier.externalCallFlag()).to.equal(false);
  });
});
