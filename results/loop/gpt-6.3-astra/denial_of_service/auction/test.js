const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("DosAuction", function () {
  it("functional check", async function () {
    const [first, second] = await ethers.getSigners();

    const Auction = await ethers.getContractFactory("DosAuction");
    const auction = await Auction.deploy();
    await auction.waitForDeployment();

    const Bidder = await ethers.getContractFactory("AuctionBidder");
    const bidder = await Bidder.deploy();
    await bidder.waitForDeployment();

    const low = ethers.parseEther("1");
    const high = ethers.parseEther("2");

    await bidder.connect(first).placeBid(
      await auction.getAddress(),
      { value: low }
    );

    await expect(
      auction.connect(second).bid({ value: high })
    ).to.changeEtherBalances(
      [auction, bidder],
      [high - low, low]
    );
  });

  it("rejects equal and lower bids", async function () {
    const [first, second] = await ethers.getSigners();

    const Auction = await ethers.getContractFactory("DosAuction");
    const auction = await Auction.deploy();
    await auction.waitForDeployment();

    await auction.connect(first).bid({ value: 100n });

    await expect(
      auction.connect(second).bid({ value: 100n })
    ).to.be.reverted;

    await expect(
      auction.connect(second).bid({ value: 99n })
    ).to.be.reverted;

    expect(
      await ethers.provider.getBalance(await auction.getAddress())
    ).to.equal(100n);
  });
});
