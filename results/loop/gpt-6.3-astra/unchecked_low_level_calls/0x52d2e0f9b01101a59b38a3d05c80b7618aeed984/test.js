const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("EtherGet", function () {
    let etherGet, receiver;

    beforeEach(async function () {
        const EtherGet = await ethers.getContractFactory("EtherGet");
        etherGet = await EtherGet.deploy();
        await etherGet.waitForDeployment();

        const TestReceiver = await ethers.getContractFactory("TestReceiver");
        receiver = await TestReceiver.deploy();
        await receiver.waitForDeployment();
    });

    it("functional check", async function () {
        await (await etherGet.getTokens(3, await receiver.getAddress())).wait();
        expect(await receiver.callCount()).to.equal(3n);
    });

    it("zero iterations perform no calls", async function () {
        await (await etherGet.getTokens(0, await receiver.getAddress())).wait();
        expect(await receiver.callCount()).to.equal(0n);
    });

    // Exploit implementation omitted.
});
