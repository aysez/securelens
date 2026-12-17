const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("Ethraffle_v4b regression tests", function () {
  let raffle, owner, buyer;

  beforeEach(async function () {
    [owner, buyer] = await ethers.getSigners();
    const Factory = await ethers.getContractFactory("Ethraffle_v4b");
    raffle = await Factory.deploy();
    await raffle.waitForDeployment();
  });

  it("functional check", async function () {
    const price = await raffle.pricePerTicket();

    await expect(raffle.connect(buyer).buyTickets({ value: price }))
      .to.emit(raffle, "TicketPurchase")
      .withArgs(1n, buyer.address, 0n);

    await expect(raffle.connect(buyer).getRefund())
      .to.emit(raffle, "TicketRefund")
      .withArgs(1n, buyer.address, 0n);

    expect(await ethers.provider.getBalance(await raffle.getAddress()))
      .to.equal(0n);
  });

  it("checks normal raffle settlement and prize accounting", async function () {
    const price = await raffle.pricePerTicket();
    const total = await raffle.totalTickets();

    await expect(
      raffle.connect(buyer).buyTickets({ value: price * total })
    ).to.emit(raffle, "RaffleResult");

    expect(await raffle.raffleId()).to.equal(2n);
    expect(await ethers.provider.getBalance(await raffle.getAddress()))
      .to.equal(0n);
  });

  // These tests assume ethers v6 and Hardhat Chai matchers.
  // They are unexecuted and do not demonstrate exploitation
  // or establish that the randomness vulnerability is fixed.
});
