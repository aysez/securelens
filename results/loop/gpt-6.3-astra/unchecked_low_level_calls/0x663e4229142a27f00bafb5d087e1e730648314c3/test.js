const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("ClockAuction regression", function () {
  let auction, receiver, owner, outsider;
  let auctionAddress, receiverAddress;

  beforeEach(async function () {
    [owner, outsider] = await ethers.getSigners();

    const Receiver = await ethers.getContractFactory("PaymentReceiver");
    receiver = await Receiver.deploy();
    await receiver.waitForDeployment();
    receiverAddress = await receiver.getAddress();

    const Auction = await ethers.getContractFactory("ClockAuction");
    auction = await Auction.deploy(receiverAddress, 500);
    await auction.waitForDeployment();
    auctionAddress = await auction.getAddress();

    await network.provider.send("hardhat_setBalance", [
      auctionAddress,
      ethers.toQuantity(ethers.parseEther("1"))
    ]);
  });

  it("functional check", async function () {
    const amount = ethers.parseEther("1");
    const before = await ethers.provider.getBalance(receiverAddress);

    await (await auction.connect(owner).withdrawBalance()).wait();

    expect(await ethers.provider.getBalance(auctionAddress)).to.equal(0n);
    expect(await ethers.provider.getBalance(receiverAddress))
      .to.equal(before + amount);
  });

  it("rejects unauthorized withdrawals", async function () {
    const before = await ethers.provider.getBalance(auctionAddress);

    await expect(
      auction.connect(outsider).withdrawBalance()
    ).to.be.reverted;

    expect(await ethers.provider.getBalance(auctionAddress))
      .to.equal(before);
  });

  // These tests cover normal withdrawal and access control.
  // They do not demonstrate exploitation or establish that the
  // unchecked-send vulnerability has been repaired.
  // Assumes ethers v6. Tests have not been executed.
});
