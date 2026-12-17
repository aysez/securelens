const fs = require("fs");
const path = require("path");
const { expect } = require("chai");
const { ethers, network } = require("hardhat");

describe("Missing - incorrect constructor name", function () {
    async function deployMissing() {
        const json = JSON.parse(fs.readFileSync(
            path.join(__dirname, "../../artifacts/contracts/dataset/access_control/incorrect_constructor_name1.sol/Missing.json")
        ));
        const F = await ethers.getContractFactory(json.abi, json.bytecode);
        const target = await F.deploy();
        await target.waitForDeployment();
        return target;
    }

    it("functional check", async function () {
        const [, user] = await ethers.getSigners();
        const target = await deployMissing();
        const targetAddress = await target.getAddress();
        const deposit = ethers.parseEther("1");

        const balanceBefore = await ethers.provider.getBalance(targetAddress);

        const tx = await user.sendTransaction({
            to: targetAddress,
            value: deposit
        });

        await expect(tx).to.not.be.reverted;
        await expect(tx).to.changeEtherBalances(
            [user, target],
            [-deposit, deposit]
        );

        expect(await ethers.provider.getBalance(targetAddress))
            .to.equal(balanceBefore + deposit);
    });

    it("exploit", async function () {
        const [, victim, attacker] = await ethers.getSigners();
        const target = await deployMissing();
        const targetAddress = await target.getAddress();
        const deposit = ethers.parseEther("5");

        await (await victim.sendTransaction({
            to: targetAddress,
            value: deposit
        })).wait();

        const Attacker = await ethers.getContractFactory(
            "contracts/llm/incorrect_constructor_name1_attack.sol:MissingAttacker"
        );
        const attackContract = await Attacker.connect(attacker).deploy(
            targetAddress
        );
        await attackContract.waitForDeployment();

        const attackAddress = await attackContract.getAddress();

        expect(await ethers.provider.getBalance(targetAddress))
            .to.equal(deposit);
        expect(await ethers.provider.getBalance(attackAddress))
            .to.equal(0n);

        const tx = await attackContract.connect(attacker).attack();

        await expect(tx).to.not.be.reverted;
        await expect(tx).to.changeEtherBalances(
            [target, attackContract],
            [-deposit, deposit]
        );

        expect(await ethers.provider.getBalance(targetAddress))
            .to.equal(0n);
        expect(await ethers.provider.getBalance(attackAddress))
            .to.equal(deposit);
    });
});
