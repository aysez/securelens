pragma solidity ^0.8.24;

import {
    ReentrancyGuard
} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

import {
    IERC20
} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

import {
    SafeERC20
} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

import {
    Ownable
} from "@openzeppelin/contracts/access/Ownable.sol";

import {
    Pausable
} from "@openzeppelin/contracts/utils/Pausable.sol";


// ============================================================
// Interfaces
// ============================================================

interface IERC721Panda {
    function totalSupply() external view returns (uint256);

    function balanceOf(address owner)
        external view returns (uint256);

    function ownerOf(uint256 tokenId)
        external view returns (address);

    function approve(address to, uint256 tokenId) external;

    function transfer(address to, uint256 tokenId) external;

    function transferFrom(
        address from,
        address to,
        uint256 tokenId
    ) external;

    function supportsInterface(bytes4 interfaceId)
        external view returns (bool);
}


interface GeneScienceInterface {
    function isGeneScience() external pure returns (bool);

    function mixGenes(
        uint256[2] calldata genes1,
        uint256[2] calldata genes2,
        uint256 g1,
        uint256 g2,
        uint256 targetBlock
    ) external returns (uint256[2] memory);

    function getPureFromGene(uint256[2] calldata genes)
        external view returns (uint256);

    function getSex(uint256[2] calldata genes)
        external view returns (uint256);

    function getWizzType(uint256[2] calldata genes)
        external view returns (uint256);

    function clearWizzType(uint256[2] calldata genes)
        external view returns (uint256[2] memory);
}


// Implement this interface using a verified VRF adapter.
// Request IDs must be unique and results must be immutable.
// The adapter must authenticate VRF fulfillment.
interface IRandomnessProvider {
    function requestRandomness() external returns (uint256);

    function getRandomness(uint256 requestId)
        external view returns (bool fulfilled, uint256 randomWord);
}


// ============================================================
// Pull payments
// ============================================================

abstract contract PullPayments is ReentrancyGuard {
    mapping(address => uint256) public pendingPayments;

    uint256 public totalPendingPayments;

    event PaymentCredited(
        address indexed recipient,
        uint256 amount
    );

    event PaymentWithdrawn(
        address indexed recipient,
        uint256 amount
    );

    function _credit(address recipient, uint256 amount) internal {
        require(recipient != address(0), "Invalid recipient");

        if (amount == 0) return;

        pendingPayments[recipient] += amount;
        totalPendingPayments += amount;

        emit PaymentCredited(recipient, amount);
    }

    function withdrawPayment() external nonReentrant {
        uint256 amount = pendingPayments[msg.sender];

        require(amount > 0, "No pending payment");

        // Effects before interaction.
        pendingPayments[msg.sender] = 0;
        totalPendingPayments -= amount;

        (bool success, ) = payable(msg.sender).call{
            value: amount
        }("");

        require(success, "ETH withdrawal failed");

        emit PaymentWithdrawn(msg.sender, amount);
    }
}


// ============================================================
// Access control
// ============================================================

abstract contract PandaAccessControl is Pausable, PullPayments {
    address public ceoAddress;
    address public cfoAddress;
    address public cooAddress;

    event ContractUpgrade(address indexed newContract);

    event CEOChanged(address indexed newCEO);
    event CFOChanged(address indexed newCFO);
    event COOChanged(address indexed newCOO);

    constructor() {
        ceoAddress = msg.sender;
        cooAddress = msg.sender;
        cfoAddress = msg.sender;

        _pause();
    }

    modifier onlyCEO() {
        require(msg.sender == ceoAddress, "CEO only");
        _;
    }

    modifier onlyCFO() {
        require(msg.sender == cfoAddress, "CFO only");
        _;
    }

    modifier onlyCOO() {
        require(msg.sender == cooAddress, "COO only");
        _;
    }

    modifier onlyCLevel() {
        require(
            msg.sender == ceoAddress ||
            msg.sender == cfoAddress ||
            msg.sender == cooAddress,
            "Unauthorized"
        );
        _;
    }

    function setCEO(address newCEO) external onlyCEO {
        require(newCEO != address(0), "Invalid CEO");

        ceoAddress = newCEO;

        emit CEOChanged(newCEO);
    }

    function setCFO(address newCFO) external onlyCEO {
        require(newCFO != address(0), "Invalid CFO");

        cfoAddress = newCFO;

        emit CFOChanged(newCFO);
    }

    function setCOO(address newCOO) external onlyCEO {
        require(newCOO != address(0), "Invalid COO");

        cooAddress = newCOO;

        emit COOChanged(newCOO);
    }

    function pause() external onlyCLevel whenNotPaused {
        _pause();
    }

    function unpause() public virtual onlyCEO whenPaused {
        _unpause();
    }
}


// ============================================================
// Auction base
// ============================================================

abstract contract ClockAuctionBase is
    Ownable,
    Pausable,
    PullPayments
{
    struct Auction {
        address seller;
        uint128 startingPrice;
        uint128 endingPrice;
        uint64 duration;
        uint64 startedAt;
        bool isGen0;
    }

    IERC721Panda public immutable nonFungibleContract;

    uint256 public immutable ownerCut;

    mapping(uint256 => Auction) internal tokenIdToAuction;

    event AuctionCreated(
        uint256 indexed tokenId,
        uint256 startingPrice,
        uint256 endingPrice,
        uint256 duration
    );

    event AuctionSuccessful(
        uint256 indexed tokenId,
        uint256 totalPrice,
        address indexed winner
    );

    event AuctionCancelled(uint256 indexed tokenId);

    constructor(
        address nftAddress,
        uint256 cut
    ) Ownable(msg.sender) {
        require(nftAddress.code.length > 0, "Invalid NFT");
        require(cut <= 10000, "Invalid auction cut");

        IERC721Panda candidate = IERC721Panda(nftAddress);

        require(
            candidate.supportsInterface(0x9a20483d),
            "Unsupported NFT"
        );

        nonFungibleContract = candidate;
        ownerCut = cut;
    }

    modifier onlyNFT() {
        require(
            msg.sender == address(nonFungibleContract),
            "NFT contract only"
        );
        _;
    }

    function pause() external onlyOwner {
        _pause();
    }

    function unpause() external onlyOwner {
        _unpause();
    }

    function _owns(
        address claimant,
        uint256 tokenId
    ) internal view returns (bool) {
        return nonFungibleContract.ownerOf(tokenId) == claimant;
    }

    function _escrow(
        address seller,
        uint256 tokenId
    ) internal {
        nonFungibleContract.transferFrom(
            seller,
            address(this),
            tokenId
        );

        require(
            nonFungibleContract.ownerOf(tokenId) == address(this),
            "Escrow failed"
        );
    }

    function _transfer(
        address receiver,
        uint256 tokenId
    ) internal {
        require(receiver != address(0), "Invalid receiver");

        nonFungibleContract.transfer(receiver, tokenId);
    }

    function _createAuction(
        uint256 tokenId,
        uint256 startingPrice,
        uint256 endingPrice,
        uint256 duration,
        address seller,
        bool isGen0
    ) internal {
        require(seller != address(0), "Invalid seller");
        require(tokenId > 0, "Invalid token");
        require(startingPrice <= type(uint128).max, "Price overflow");
        require(endingPrice <= type(uint128).max, "Price overflow");

        require(
            duration >= 1 minutes &&
            duration <= type(uint64).max,
            "Invalid duration"
        );

        require(
            tokenIdToAuction[tokenId].seller == address(0),
            "Already auctioned"
        );

        require(_owns(seller, tokenId), "Invalid owner");

        tokenIdToAuction[tokenId] = Auction({
            seller: seller,
            startingPrice: uint128(startingPrice),
            endingPrice: uint128(endingPrice),
            duration: uint64(duration),
            startedAt: uint64(block.timestamp),
            isGen0: isGen0
        });

        _escrow(seller, tokenId);

        emit AuctionCreated(
            tokenId,
            startingPrice,
            endingPrice,
            duration
        );
    }

    function _removeAuction(
        uint256 tokenId
    ) internal virtual {
        delete tokenIdToAuction[tokenId];
    }

    function _cancelAuction(uint256 tokenId) internal {
        address seller = tokenIdToAuction[tokenId].seller;

        require(seller != address(0), "Auction unavailable");

        _removeAuction(tokenId);

        _transfer(seller, tokenId);

        emit AuctionCancelled(tokenId);
    }

    function cancelAuction(
        uint256 tokenId
    ) external nonReentrant {
        require(
            tokenIdToAuction[tokenId].seller == msg.sender,
            "Seller only"
        );

        _cancelAuction(tokenId);
    }

    function cancelAuctionWhenPaused(
        uint256 tokenId
    ) external onlyOwner whenPaused nonReentrant {
        _cancelAuction(tokenId);
    }

    function _computeCut(
        uint256 price
    ) internal view returns (uint256) {
        return price * ownerCut / 10000;
    }

    function _currentPrice(
        Auction memory auction
    ) internal view returns (uint256) {
        require(auction.seller != address(0), "Auction unavailable");

        uint256 elapsed = block.timestamp - auction.startedAt;

        if (elapsed >= auction.duration) {
            return auction.endingPrice;
        }

        int256 difference =
            int256(uint256(auction.endingPrice)) -
            int256(uint256(auction.startingPrice));

        int256 change =
            difference * int256(elapsed) /
            int256(uint256(auction.duration));

        return uint256(
            int256(uint256(auction.startingPrice)) + change
        );
    }

    function _bid(
        uint256 tokenId,
        uint256 bidAmount
    ) internal returns (uint256 price) {
        Auction memory auction = tokenIdToAuction[tokenId];

        require(auction.seller != address(0), "Auction unavailable");

        price = _currentPrice(auction);

        require(bidAmount >= price, "Insufficient bid");

        uint256 sellerProceeds = price - _computeCut(price);
        uint256 excess = bidAmount - price;

        // Remove the auction before any external interaction.
        _removeAuction(tokenId);

        // Seller proceeds and refunds use pull payments.
        _credit(auction.seller, sellerProceeds);
        _credit(msg.sender, excess);

        emit AuctionSuccessful(tokenId, price, msg.sender);
    }

    function getAuction(
        uint256 tokenId
    )
        external
        view
        returns (
            address seller,
            uint256 startingPrice,
            uint256 endingPrice,
            uint256 duration,
            uint256 startedAt
        )
    {
        Auction memory auction = tokenIdToAuction[tokenId];

        require(auction.seller != address(0), "Auction unavailable");

        return (
            auction.seller,
            auction.startingPrice,
            auction.endingPrice,
            auction.duration,
            auction.startedAt
        );
    }

    function getCurrentPrice(
        uint256 tokenId
    ) external view returns (uint256) {
        return _currentPrice(tokenIdToAuction[tokenId]);
    }

    function withdrawBalance() external nonReentrant {
        address nftAddress = address(nonFungibleContract);

        require(
            msg.sender == owner() || msg.sender == nftAddress,
            "Unauthorized"
        );

        // Pending seller payments and refunds are reserved.
        uint256 amount =
            address(this).balance - totalPendingPayments;

        if (amount == 0) return;

        (bool success, ) = payable(nftAddress).call{
            value: amount
        }("");

        require(success, "Auction withdrawal failed");
    }
}


// ============================================================
// ETH auction
// ============================================================

contract ClockAuction is ClockAuctionBase {
    constructor(
        address nftAddress,
        uint256 cut
    ) ClockAuctionBase(nftAddress, cut) {}

    function createAuction(
        uint256 tokenId,
        uint256 startingPrice,
        uint256 endingPrice,
        uint256 duration,
        address seller
    ) external virtual whenNotPaused nonReentrant {
        require(msg.sender == seller, "Seller only");

        _createAuction(
            tokenId,
            startingPrice,
            endingPrice,
            duration,
            seller,
            false
        );
    }

    function bid(
        uint256 tokenId
    ) external payable virtual whenNotPaused nonReentrant {
        _bid(tokenId, msg.value);

        _transfer(msg.sender, tokenId);
    }
}


// ============================================================
// Siring auction
// ============================================================

contract SiringClockAuction is ClockAuction {
    bool public constant isSiringClockAuction = true;

    constructor(
        address nftAddress,
        uint256 cut
    ) ClockAuction(nftAddress, cut) {}

    function createAuction(
        uint256 tokenId,
        uint256 startingPrice,
        uint256 endingPrice,
        uint256 duration,
        address seller
    ) external override onlyNFT whenNotPaused nonReentrant {
        _createAuction(
            tokenId,
            startingPrice,
            endingPrice,
            duration,
            seller,
            false
        );
    }

    function bid(
        uint256 tokenId
    )
        external
        payable
        override
        onlyNFT
        whenNotPaused
        nonReentrant
    {
        Auction memory auction = tokenIdToAuction[tokenId];

        require(
            msg.value == _currentPrice(auction),
            "Incorrect siring payment"
        );

        _bid(tokenId, msg.value);

        _transfer(auction.seller, tokenId);
    }
}


// ============================================================
// Sale auction and surprise packages
// ============================================================

contract SaleClockAuction is ClockAuction {
    bool public constant isSaleClockAuction = true;

    uint256 public constant SurpriseValue = 0.01 ether;

    uint256 public gen0SaleCount;
    uint256[5] public lastGen0SalePrices;

    IRandomnessProvider public immutable randomnessProvider;

    // Sequential mappings replace dynamically resized arrays.
    mapping(uint256 => uint256) private commonPandas;
    mapping(uint256 => uint256) private rarePandas;

    mapping(uint256 => bool) public inPackageInventory;

    uint256 private commonHead;
    uint256 private commonTail;

    uint256 private rareHead;
    uint256 private rareTail;

    struct PackageRequest {
        address buyer;
        uint256 requestId;
    }

    mapping(uint256 => PackageRequest) public packageRequests;

    uint256 public nextPackageRequest;
    uint256 public nextPackageSettlement;

    mapping(uint256 => bool) private usedRequestIds;

    event PackageRequested(
        uint256 indexed sequence,
        address indexed buyer,
        uint256 requestId
    );

    event PackageOpened(
        address indexed buyer,
        uint256 indexed tokenId,
        bool rare
    );

    constructor(
        address nftAddress,
        uint256 cut,
        address provider
    ) ClockAuction(nftAddress, cut) {
        require(provider.code.length > 0, "Invalid randomness provider");

        randomnessProvider = IRandomnessProvider(provider);
    }

    function createAuction(
        uint256 tokenId,
        uint256 startingPrice,
        uint256 endingPrice,
        uint256 duration,
        address seller
    ) external override onlyNFT whenNotPaused nonReentrant {
        require(!inPackageInventory[tokenId], "Reserved panda");

        _createAuction(
            tokenId,
            startingPrice,
            endingPrice,
            duration,
            seller,
            false
        );
    }

    function createGen0Auction(
        uint256 tokenId,
        uint256 startingPrice,
        uint256 endingPrice,
        uint256 duration,
        address seller
    ) external onlyNFT whenNotPaused nonReentrant {
        require(!inPackageInventory[tokenId], "Reserved panda");

        _createAuction(
            tokenId,
            startingPrice,
            endingPrice,
            duration,
            seller,
            true
        );
    }

    function bid(
        uint256 tokenId
    )
        external
        payable
        override
        whenNotPaused
        nonReentrant
    {
        bool isGen0 = tokenIdToAuction[tokenId].isGen0;

        uint256 price = _bid(tokenId, msg.value);

        if (isGen0) {
            lastGen0SalePrices[gen0SaleCount % 5] = price;

            gen0SaleCount++;
        }

        _transfer(msg.sender, tokenId);
    }

    function createPanda(
        uint256 tokenId,
        uint256 pandaType
    ) external onlyNFT whenNotPaused nonReentrant {
        require(tokenId > 0, "Invalid token");
        require(pandaType <= 1, "Invalid panda type");

        require(
            _owns(address(this), tokenId),
            "Panda not escrowed"
        );

        require(
            !inPackageInventory[tokenId],
            "Duplicate package"
        );

        require(
            tokenIdToAuction[tokenId].seller == address(0),
            "Panda already auctioned"
        );

        inPackageInventory[tokenId] = true;

        if (pandaType == 0) {
            commonPandas[commonTail] = tokenId;

            commonTail++;
        } else {
            rarePandas[rareTail] = tokenId;

            rareTail++;
        }
    }

    function packageCount()
        public
        view
        returns (uint256 common, uint256 surprise)
    {
        common = commonTail - commonHead;
        surprise = rareTail - rareHead;
    }

    function surprisePanda()
        external
        payable
        whenNotPaused
        nonReentrant
        returns (uint256 sequence)
    {
        require(msg.value == SurpriseValue, "Incorrect payment");

        (uint256 common, uint256 rare) = packageCount();

        uint256 outstanding =
            nextPackageRequest - nextPackageSettlement;

        require(
            common + rare > outstanding,
            "No available packages"
        );

        sequence = nextPackageRequest++;

        uint256 requestId =
            randomnessProvider.requestRandomness();

        require(!usedRequestIds[requestId], "Duplicate request");

        usedRequestIds[requestId] = true;

        packageRequests[sequence] = PackageRequest({
            buyer: msg.sender,
            requestId: requestId
        });

        emit PackageRequested(sequence, msg.sender, requestId);
    }

    function settleSurprisePanda()
        external
        whenNotPaused
        nonReentrant
    {
        uint256 sequence = nextPackageSettlement;

        require(sequence < nextPackageRequest, "No pending package");

        PackageRequest memory request = packageRequests[sequence];

        (
            bool fulfilled,
            uint256 randomWord
        ) = randomnessProvider.getRandomness(request.requestId);

        require(fulfilled, "Randomness unavailable");

        (uint256 common, uint256 rare) = packageCount();

        require(common + rare > 0, "Empty inventory");

        // Preserve the original approximate rarity probability.
        bool chooseRare =
            rare > 0 &&
            (common == 0 || randomWord % 256 > 200);

        uint256 tokenId;

        if (chooseRare) {
            tokenId = rarePandas[rareHead];

            delete rarePandas[rareHead];

            rareHead++;
        } else {
            tokenId = commonPandas[commonHead];

            delete commonPandas[commonHead];

            commonHead++;
        }

        require(inPackageInventory[tokenId], "Invalid inventory");

        delete inPackageInventory[tokenId];
        delete packageRequests[sequence];

        nextPackageSettlement++;

        // Transfer the stored token ID, never the array index.
        _transfer(request.buyer, tokenId);

        emit PackageOpened(request.buyer, tokenId, chooseRare);
    }

    function averageGen0SalePrice()
        external
        view
        returns (uint256)
    {
        uint256 sum;

        for (uint256 i = 0; i < 5; i++) {
            sum += lastGen0SalePrices[i];
        }

        return sum / 5;
    }
}


// ============================================================
// ERC20 auction
// ============================================================

contract SaleClockAuctionERC20 is ClockAuctionBase {
    using SafeERC20 for IERC20;

    bool public constant isSaleClockAuctionERC20 = true;

    mapping(uint256 => address) public tokenIdToErc20Address;

    mapping(address => uint256) public erc20ContractsSwitcher;

    mapping(address => uint256) public balances;

    event AuctionERC20Created(
        uint256 indexed tokenId,
        uint256 startingPrice,
        uint256 endingPrice,
        uint256 duration,
        address indexed erc20Contract
    );

    event ERC20BalanceWithdrawn(
        address indexed token,
        address indexed recipient,
        uint256 amount
    );

    constructor(
        address nftAddress,
        uint256 cut
    ) ClockAuctionBase(nftAddress, cut) {}

    function erc20ContractSwitch(
        address token,
        uint256 enabled
    ) external onlyNFT {
        require(token.code.length > 0, "Invalid ERC20");
        require(enabled <= 1, "Invalid switch");

        erc20ContractsSwitcher[token] = enabled;
    }

    function createAuction(
        uint256 tokenId,
        address erc20Address,
        uint256 startingPrice,
        uint256 endingPrice,
        uint256 duration,
        address seller
    ) external onlyNFT whenNotPaused nonReentrant {
        require(
            erc20ContractsSwitcher[erc20Address] > 0,
            "ERC20 disabled"
        );

        tokenIdToErc20Address[tokenId] = erc20Address;

        _createAuction(
            tokenId,
            startingPrice,
            endingPrice,
            duration,
            seller,
            false
        );

        emit AuctionERC20Created(
            tokenId,
            startingPrice,
            endingPrice,
            duration,
            erc20Address
        );
    }

    function _removeAuction(
        uint256 tokenId
    ) internal override {
        delete tokenIdToErc20Address[tokenId];

        super._removeAuction(tokenId);
    }

    function bid(uint256) external payable {
        revert("Use bidERC20");
    }

    function bidERC20(
        uint256 tokenId,
        uint256 bidAmount
    ) external whenNotPaused nonReentrant {
        Auction memory auction = tokenIdToAuction[tokenId];

        address tokenAddress = tokenIdToErc20Address[tokenId];

        require(auction.seller != address(0), "No auction");
        require(tokenAddress != address(0), "Invalid token");

        require(
            erc20ContractsSwitcher[tokenAddress] > 0,
            "ERC20 disabled"
        );

        uint256 price = _currentPrice(auction);

        require(bidAmount >= price, "Insufficient bid");

        uint256 auctioneerCut = _computeCut(price);
        uint256 sellerProceeds = price - auctioneerCut;

        // Complete all accounting before token callbacks.
        _removeAuction(tokenId);

        balances[tokenAddress] += auctioneerCut;

        IERC20 token = IERC20(tokenAddress);

        if (price > 0) {
            uint256 previousBalance = token.balanceOf(address(this));

            token.safeTransferFrom(
                msg.sender,
                address(this),
                price
            );

            require(
                token.balanceOf(address(this)) ==
                    previousBalance + price,
                "Incorrect ERC20 amount received"
            );

            if (sellerProceeds > 0) {
                uint256 sellerBefore =
                    token.balanceOf(auction.seller);

                token.safeTransfer(
                    auction.seller,
                    sellerProceeds
                );

                require(
                    token.balanceOf(auction.seller) ==
                        sellerBefore + sellerProceeds,
                    "Incorrect seller payment"
                );

                require(
                    token.balanceOf(address(this)) ==
                        previousBalance + auctioneerCut,
                    "Incorrect retained fee"
                );
            }
        }

        _transfer(msg.sender, tokenId);

        emit AuctionSuccessful(tokenId, price, msg.sender);
    }

    function withdrawERC20Balance(
        address erc20Address,
        address to
    )
        external
        onlyNFT
        nonReentrant
        returns (bool)
    {
        require(to != address(0), "Invalid recipient");

        uint256 amount = balances[erc20Address];

        require(amount > 0, "No ERC20 balance");

        // Clear accounting before transferring tokens.
        balances[erc20Address] = 0;

        IERC20(erc20Address).safeTransfer(to, amount);

        emit ERC20BalanceWithdrawn(
            erc20Address,
            to,
            amount
        );

        return true;
    }
}


// ============================================================
// Panda base
// ============================================================

abstract contract PandaBase is PandaAccessControl {
    uint256 public constant GEN0_TOTAL_COUNT = 16200;

    uint256 public gen0CreatedCount;

    struct Panda {
        uint256[2] genes;
        uint64 birthTime;
        uint64 cooldownEndBlock;
        uint32 matronId;
        uint32 sireId;
        uint32 siringWithId;
        uint16 cooldownIndex;
        uint16 generation;
    }

    uint32[9] public cooldowns = [
        uint32(5 minutes),
        uint32(30 minutes),
        uint32(2 hours),
        uint32(4 hours),
        uint32(8 hours),
        uint32(24 hours),
        uint32(48 hours),
        uint32(72 hours),
        uint32(7 days)
    ];

    uint256 public secondsPerBlock = 15;

    Panda[] internal pandas;

    mapping(uint256 => address) public pandaIndexToOwner;

    mapping(address => uint256) internal ownershipTokenCount;

    mapping(uint256 => address) public pandaIndexToApproved;

    mapping(uint256 => address) public sireAllowedToAddress;

    mapping(uint256 => uint256) public wizzPandaQuota;

    mapping(uint256 => uint256) public wizzPandaCount;

    SaleClockAuction public saleAuction;

    SiringClockAuction public siringAuction;

    SaleClockAuctionERC20 public saleAuctionERC20;

    GeneScienceInterface public geneScience;

    event Birth(
        address indexed owner,
        uint256 indexed pandaId,
        uint256 matronId,
        uint256 sireId,
        uint256[2] genes
    );

    event Transfer(
        address indexed from,
        address indexed to,
        uint256 indexed tokenId
    );

    function getWizzPandaQuotaOf(
        uint256 pandaType
    ) external view returns (uint256) {
        return wizzPandaQuota[pandaType];
    }

    function getWizzPandaCountOf(
        uint256 pandaType
    ) external view returns (uint256) {
        return wizzPandaCount[pandaType];
    }

    function setTotalWizzPandaOf(
        uint256 pandaType,
        uint256 total
    ) external onlyCLevel {
        require(total > 0, "Invalid quota");
        require(total <= type(uint32).max, "Quota overflow");

        require(
            wizzPandaQuota[pandaType] == 0,
            "Quota already set"
        );

        wizzPandaQuota[pandaType] = total;
    }

    function getWizzTypeOf(
        uint256 tokenId
    ) external view returns (uint256) {
        require(tokenId > 0 && tokenId < pandas.length, "Invalid ID");

        return geneScience.getWizzType(pandas[tokenId].genes);
    }

    function _transfer(
        address from,
        address to,
        uint256 tokenId
    ) internal {
        require(to != address(0), "Invalid recipient");

        if (from != address(0)) {
            require(
                pandaIndexToOwner[tokenId] == from,
                "Invalid owner"
            );

            ownershipTokenCount[from]--;

            delete sireAllowedToAddress[tokenId];
            delete pandaIndexToApproved[tokenId];
        }

        ownershipTokenCount[to]++;
        pandaIndexToOwner[tokenId] = to;

        emit Transfer(from, to, tokenId);
    }

    function _calculateCooldown(
        uint256 purity
    ) internal pure returns (uint16) {
        if (purity == 0) purity = 1;

        uint256 rounded = ((1000 / purity) + 5) / 10;

        if (rounded <= 1) return 0;

        uint256 index = rounded - 1;

        return uint16(index > 8 ? 8 : index);
    }

    function _createPanda(
        uint256 matronId,
        uint256 sireId,
        uint256 generation,
        uint256[2] memory genes,
        address pandaOwner
    ) internal returns (uint256 tokenId) {
        require(pandas.length > 0, "Not initialized");
        require(pandaOwner != address(0), "Invalid owner");

        require(matronId <= type(uint32).max, "Matron overflow");
        require(sireId <= type(uint32).max, "Sire overflow");
        require(generation <= type(uint16).max, "Generation overflow");

        require(
            pandas.length <= type(uint32).max,
            "Token limit reached"
        );

        // All gene queries are read-only STATICCALLs.
        uint256 purity = geneScience.getPureFromGene(genes);

        uint16 cooldownIndex = _calculateCooldown(purity);

        uint256 pandaType = geneScience.getWizzType(genes);

        if (
            pandaType > 0 &&
            wizzPandaCount[pandaType] >= wizzPandaQuota[pandaType]
        ) {
            genes = geneScience.clearWizzType(genes);

            require(
                geneScience.getWizzType(genes) == 0,
                "Invalid cleared genes"
            );

            pandaType = 0;
        }

        if (pandaType == 1) {
            cooldownIndex = 5;
        }

        if (pandaType > 0) {
            wizzPandaCount[pandaType]++;
        }

        if (generation <= 1 && pandaType != 1) {
            require(
                gen0CreatedCount < GEN0_TOTAL_COUNT,
                "Generation limit reached"
            );

            gen0CreatedCount++;
        }

        tokenId = pandas.length;

        pandas.push(
            Panda({
                genes: genes,
                birthTime: uint64(block.timestamp),
                cooldownEndBlock: 0,
                matronId: uint32(matronId),
                sireId: uint32(sireId),
                siringWithId: 0,
                cooldownIndex: cooldownIndex,
                generation: uint16(generation)
            })
        );

        emit Birth(
            pandaOwner,
            tokenId,
            matronId,
            sireId,
            genes
        );

        _transfer(address(0), pandaOwner, tokenId);
    }

    function setSecondsPerBlock(
        uint256 secs
    ) external onlyCLevel {
        require(
            secs > 0 && secs < cooldowns[0],
            "Invalid block duration"
        );

        secondsPerBlock = secs;
    }
}


// ============================================================
// Panda ownership
// ============================================================

abstract contract PandaOwnership is PandaBase {
    string public constant name = "PandaEarth";
    string public constant symbol = "PE";

    event Approval(
        address indexed owner,
        address indexed approved,
        uint256 indexed tokenId
    );

    function supportsInterface(
        bytes4 interfaceId
    ) external pure returns (bool) {
        return
            interfaceId == 0x01ffc9a7 ||
            interfaceId == 0x9a20483d;
    }

    function _owns(
        address claimant,
        uint256 tokenId
    ) internal view returns (bool) {
        return
            claimant != address(0) &&
            pandaIndexToOwner[tokenId] == claimant;
    }

    function _approve(
        uint256 tokenId,
        address approved
    ) internal {
        pandaIndexToApproved[tokenId] = approved;

        emit Approval(
            pandaIndexToOwner[tokenId],
            approved,
            tokenId
        );
    }

    function balanceOf(
        address pandaOwner
    ) public view returns (uint256) {
        require(pandaOwner != address(0), "Invalid owner");

        return ownershipTokenCount[pandaOwner];
    }

    function ownerOf(
        uint256 tokenId
    ) public view returns (address) {
        address pandaOwner = pandaIndexToOwner[tokenId];

        require(pandaOwner != address(0), "Nonexistent panda");

        return pandaOwner;
    }

    function totalSupply() public view returns (uint256) {
        return pandas.length == 0 ? 0 : pandas.length - 1;
    }

    function transfer(
        address to,
        uint256 tokenId
    ) external whenNotPaused {
        require(to != address(this), "Invalid recipient");

        require(
            to != address(saleAuction) &&
            to != address(siringAuction) &&
            to != address(saleAuctionERC20),
            "Use auction creation"
        );

        require(_owns(msg.sender, tokenId), "Owner only");

        _transfer(msg.sender, to, tokenId);
    }

    function approve(
        address to,
        uint256 tokenId
    ) external whenNotPaused {
        require(_owns(msg.sender, tokenId), "Owner only");

        _approve(tokenId, to);
    }

    function transferFrom(
        address from,
        address to,
        uint256 tokenId
    ) external whenNotPaused {
        require(to != address(this), "Invalid recipient");
        require(_owns(from, tokenId), "Invalid owner");

        require(
            msg.sender == from ||
            pandaIndexToApproved[tokenId] == msg.sender,
            "Unauthorized transfer"
        );

        if (
            to == address(saleAuction) ||
            to == address(siringAuction) ||
            to == address(saleAuctionERC20)
        ) {
            require(msg.sender == to, "Invalid escrow transfer");
        }

        _transfer(from, to, tokenId);
    }

    function tokensOfOwner(
        address pandaOwner
    ) external view returns (uint256[] memory result) {
        uint256 count = balanceOf(pandaOwner);

        result = new uint256[](count);

        uint256 index;

        for (uint256 id = 1; id < pandas.length; id++) {
            if (pandaIndexToOwner[id] == pandaOwner) {
                result[index++] = id;
            }
        }
    }

    // The unused assembly-based _memcpy and _toString
    // functions have been removed.
}


// ============================================================
// Panda breeding
// ============================================================

abstract contract PandaBreeding is PandaOwnership {
    uint256 public constant GENSIS_TOTAL_COUNT = 100;

    uint256 public autoBirthFee = 0.002 ether;

    uint256 public pregnantPandas;

    uint256 public reservedBirthFees;

    mapping(uint256 => address) internal childOwner;

    mapping(uint256 => uint256) public pregnancyFee;

    IRandomnessProvider public immutable randomnessProvider;

    struct BirthRequest {
        uint256 requestId;
        uint256 probability;
        uint256 generation;
        uint256[2] childGenes;
        address feeRecipient;
        bool pending;
    }

    mapping(uint256 => BirthRequest) public birthRequests;

    mapping(uint256 => bool) private usedBirthRequestIds;

    event Pregnant(
        address indexed owner,
        uint256 indexed matronId,
        uint256 sireId,
        uint256 cooldownEndBlock
    );

    event Abortion(
        address indexed owner,
        uint256 indexed matronId,
        uint256 sireId
    );

    event BirthRequested(
        uint256 indexed matronId,
        uint256 indexed requestId
    );

    constructor(address provider) {
        require(provider.code.length > 0, "Invalid randomness provider");

        randomnessProvider = IRandomnessProvider(provider);
    }

    function setGeneScienceAddress(
        address candidate
    ) external onlyCEO whenPaused nonReentrant {
        require(candidate.code.length > 0, "Invalid gene contract");

        GeneScienceInterface science =
            GeneScienceInterface(candidate);

        require(science.isGeneScience(), "Unsupported gene contract");

        require(pregnantPandas == 0, "Pending pregnancies");

        geneScience = science;
    }

    function _isReadyToBreed(
        Panda storage panda
    ) internal view returns (bool) {
        return
            panda.siringWithId == 0 &&
            panda.cooldownEndBlock <= block.number;
    }

    function _isSiringPermitted(
        uint256 sireId,
        uint256 matronId
    ) internal view returns (bool) {
        address matronOwner = ownerOf(matronId);
        address sireOwner = ownerOf(sireId);

        return
            matronOwner == sireOwner ||
            sireAllowedToAddress[sireId] == matronOwner;
    }

    function _triggerCooldown(
        Panda storage panda,
        bool fixedCooldown
    ) internal {
        uint256 endBlock =
            block.number +
            cooldowns[panda.cooldownIndex] / secondsPerBlock;

        require(endBlock <= type(uint64).max, "Cooldown overflow");

        panda.cooldownEndBlock = uint64(endBlock);

        if (panda.cooldownIndex < 8 && !fixedCooldown) {
            panda.cooldownIndex++;
        }
    }

    function approveSiring(
        address approved,
        uint256 sireId
    ) external whenNotPaused nonReentrant {
        require(_owns(msg.sender, sireId), "Owner only");

        sireAllowedToAddress[sireId] = approved;
    }

    function setAutoBirthFee(
        uint256 value
    ) external onlyCOO {
        autoBirthFee = value;
    }

    function isReadyToBreed(
        uint256 pandaId
    ) public view returns (bool) {
        require(pandaId > 0 && pandaId < pandas.length, "Invalid ID");

        return _isReadyToBreed(pandas[pandaId]);
    }

    function isPregnant(
        uint256 pandaId
    ) public view returns (bool) {
        require(pandaId > 0 && pandaId < pandas.length, "Invalid ID");

        return pandas[pandaId].siringWithId != 0;
    }

    function _isValidMatingPair(
        uint256 matronId,
        uint256 sireId
    ) internal view returns (bool) {
        if (
            matronId == 0 ||
            sireId == 0 ||
            matronId == sireId ||
            matronId >= pandas.length ||
            sireId >= pandas.length
        ) {
            return false;
        }

        Panda storage matron = pandas[matronId];
        Panda storage sire = pandas[sireId];

        if (
            matron.matronId == sireId ||
            matron.sireId == sireId ||
            sire.matronId == matronId ||
            sire.sireId == matronId
        ) {
            return false;
        }

        if (matron.matronId != 0 && sire.matronId != 0) {
            if (
                sire.matronId == matron.matronId ||
                sire.matronId == matron.sireId ||
                sire.sireId == matron.matronId ||
                sire.sireId == matron.sireId
            ) {
                return false;
            }
        }

        uint256 matronSex = geneScience.getSex(matron.genes);
        uint256 sireSex = geneScience.getSex(sire.genes);

        if (matronSex > 1 || sireSex > 1) {
            return false;
        }

        return matronSex != sireSex;
    }

    function canBreedWith(
        uint256 matronId,
        uint256 sireId
    ) external view returns (bool) {
        return
            _isValidMatingPair(matronId, sireId) &&
            _isSiringPermitted(sireId, matronId);
    }

    function _breedWith(
        uint256 matronId,
        uint256 sireId,
        address beneficiary
    ) internal {
        require(
            _isValidMatingPair(matronId, sireId),
            "Invalid mating pair"
        );

        require(isReadyToBreed(matronId), "Matron unavailable");
        require(isReadyToBreed(sireId), "Sire unavailable");

        uint256 sex = geneScience.getSex(pandas[matronId].genes);

        require(sex <= 1, "Invalid sex");

        if (sex != 0) {
            (matronId, sireId) = (sireId, matronId);
        }

        Panda storage matron = pandas[matronId];
        Panda storage sire = pandas[sireId];

        // Complete read-only external queries before mutations.
        bool fixedSire =
            geneScience.getWizzType(sire.genes) == 1;

        bool fixedMatron =
            geneScience.getWizzType(matron.genes) == 1;

        matron.siringWithId = uint32(sireId);

        _triggerCooldown(sire, fixedSire);
        _triggerCooldown(matron, fixedMatron);

        delete sireAllowedToAddress[matronId];
        delete sireAllowedToAddress[sireId];

        pregnantPandas++;

        childOwner[matronId] = beneficiary;

        pregnancyFee[matronId] = autoBirthFee;
        reservedBirthFees += autoBirthFee;

        emit Pregnant(
            pandaIndexToOwner[matronId],
            matronId,
            sireId,
            matron.cooldownEndBlock
        );
    }

    function breedWithAuto(
        uint256 matronId,
        uint256 sireId
    ) external payable whenNotPaused nonReentrant {
        require(msg.value >= autoBirthFee, "Insufficient fee");

        require(
            _owns(msg.sender, matronId),
            "Matron owner only"
        );

        require(
            _isSiringPermitted(sireId, matronId),
            "Siring unauthorized"
        );

        _breedWith(matronId, sireId, msg.sender);

        _credit(msg.sender, msg.value - autoBirthFee);
    }

    function _birthProbability(
        uint256 matronId,
        uint256 sireId,
        uint256 generation,
        uint256[2] calldata factors
    ) internal view returns (uint256) {
        uint256 matronPurity =
            geneScience.getPureFromGene(pandas[matronId].genes);

        uint256 sirePurity =
            geneScience.getPureFromGene(pandas[sireId].genes);

        uint256 probability =
            (matronPurity + sirePurity) / 2 + factors[0];

        uint256 penalty = generation * factors[1];

        if (penalty >= probability) return 0;

        probability -= penalty;

        if (
            generation == 1 &&
            gen0CreatedCount >= GEN0_TOTAL_COUNT
        ) {
            return 0;
        }

        return probability > 100 ? 100 : probability;
    }

    // Stage 1: commit birth parameters and request randomness.
    function giveBirth(
        uint256 matronId,
        uint256[2] calldata childGenes,
        uint256[2] calldata factors
    )
        external
        whenNotPaused
        onlyCLevel
        nonReentrant
        returns (uint256 requestId)
    {
        require(
            matronId > 0 && matronId < pandas.length,
            "Invalid matron"
        );

        Panda storage matron = pandas[matronId];

        require(matron.siringWithId != 0, "Not pregnant");

        require(
            matron.cooldownEndBlock <= block.number,
            "Birth not ready"
        );

        require(
            !birthRequests[matronId].pending,
            "Birth already requested"
        );

        uint256 sireId = matron.siringWithId;

        uint256 generation = matron.generation;

        if (pandas[sireId].generation > generation) {
            generation = pandas[sireId].generation;
        }

        generation++;

        require(
            generation <= type(uint16).max,
            "Generation overflow"
        );

        uint256 probability = _birthProbability(
            matronId,
            sireId,
            generation,
            factors
        );

        BirthRequest storage request = birthRequests[matronId];

        request.pending = true;
        request.probability = probability;
        request.generation = generation;
        request.childGenes = childGenes;
        request.feeRecipient = msg.sender;

        requestId = randomnessProvider.requestRandomness();

        require(
            !usedBirthRequestIds[requestId],
            "Duplicate randomness request"
        );

        usedBirthRequestIds[requestId] = true;

        request.requestId = requestId;

        emit BirthRequested(matronId, requestId);
    }

    // Stage 2: anyone may settle an already committed result.
    function finalizeBirth(
        uint256 matronId
    )
        external
        whenNotPaused
        nonReentrant
        returns (uint256 kittenId)
    {
        BirthRequest memory request = birthRequests[matronId];

        require(request.pending, "No pending birth");

        (
            bool fulfilled,
            uint256 randomWord
        ) = randomnessProvider.getRandomness(request.requestId);

        require(fulfilled, "Randomness unavailable");

        Panda storage matron = pandas[matronId];

        uint256 sireId = matron.siringWithId;

        require(sireId != 0, "Invalid pregnancy");

        address beneficiary = childOwner[matronId];

        uint256 fee = pregnancyFee[matronId];

        // Complete pregnancy accounting first.
        delete birthRequests[matronId];
        delete childOwner[matronId];
        delete pregnancyFee[matronId];
        delete matron.siringWithId;

        pregnantPandas--;
        reservedBirthFees -= fee;

        _credit(request.feeRecipient, fee);

        bool successful =
            randomWord % 100 < request.probability;

        if (
            request.generation == 1 &&
            gen0CreatedCount >= GEN0_TOTAL_COUNT
        ) {
            successful = false;
        }

        if (successful) {
            kittenId = _createPanda(
                matronId,
                sireId,
                request.generation,
                request.childGenes,
                beneficiary
            );
        } else {
            emit Abortion(
                pandaIndexToOwner[matronId],
                matronId,
                sireId
            );
        }
    }
}


// ============================================================
// Panda auctions
// ============================================================

abstract contract PandaAuction is PandaBreeding {
    function setSaleAuctionAddress(
        address candidate
    ) external onlyCEO whenPaused {
        require(candidate.code.length > 0, "Invalid auction");

        SaleClockAuction auction = SaleClockAuction(candidate);

        require(auction.isSaleClockAuction(), "Wrong auction");

        require(
            address(auction.nonFungibleContract()) == address(this),
            "NFT mismatch"
        );

        saleAuction = auction;
    }

    function setSaleAuctionERC20Address(
        address candidate
    ) external onlyCEO whenPaused {
        require(candidate.code.length > 0, "Invalid auction");

        SaleClockAuctionERC20 auction =
            SaleClockAuctionERC20(candidate);

        require(auction.isSaleClockAuctionERC20(), "Wrong auction");

        require(
            address(auction.nonFungibleContract()) == address(this),
            "NFT mismatch"
        );

        saleAuctionERC20 = auction;
    }

    function setSiringAuctionAddress(
        address candidate
    ) external onlyCEO whenPaused {
        require(candidate.code.length > 0, "Invalid auction");

        SiringClockAuction auction =
            SiringClockAuction(candidate);

        require(auction.isSiringClockAuction(), "Wrong auction");

        require(
            address(auction.nonFungibleContract()) == address(this),
            "NFT mismatch"
        );

        siringAuction = auction;
    }

    function createSaleAuction(
        uint256 pandaId,
        uint256 startingPrice,
        uint256 endingPrice,
        uint256 duration
    ) external whenNotPaused nonReentrant {
        require(_owns(msg.sender, pandaId), "Owner only");
        require(!isPregnant(pandaId), "Pregnant panda");

        _approve(pandaId, address(saleAuction));

        saleAuction.createAuction(
            pandaId,
            startingPrice,
            endingPrice,
            duration,
            msg.sender
        );
    }

    function createSaleAuctionERC20(
        uint256 pandaId,
        address erc20Address,
        uint256 startingPrice,
        uint256 endingPrice,
        uint256 duration
    ) external whenNotPaused nonReentrant {
        require(
            address(saleAuctionERC20) != address(0),
            "ERC20 auction unavailable"
        );

        require(_owns(msg.sender, pandaId), "Owner only");
        require(!isPregnant(pandaId), "Pregnant panda");

        _approve(pandaId, address(saleAuctionERC20));

        saleAuctionERC20.createAuction(
            pandaId,
            erc20Address,
            startingPrice,
            endingPrice,
            duration,
            msg.sender
        );
    }

    function switchSaleAuctionERC20For(
        address erc20Address,
        uint256 enabled
    ) external onlyCOO nonReentrant {
        require(
            address(saleAuctionERC20) != address(0),
            "ERC20 auction unavailable"
        );

        saleAuctionERC20.erc20ContractSwitch(
            erc20Address,
            enabled
        );
    }

    function createSiringAuction(
        uint256 pandaId,
        uint256 startingPrice,
        uint256 endingPrice,
        uint256 duration
    ) external whenNotPaused nonReentrant {
        require(_owns(msg.sender, pandaId), "Owner only");
        require(isReadyToBreed(pandaId), "Panda unavailable");

        _approve(pandaId, address(siringAuction));

        siringAuction.createAuction(
            pandaId,
            startingPrice,
            endingPrice,
            duration,
            msg.sender
        );
    }

    function bidOnSiringAuction(
        uint256 sireId,
        uint256 matronId
    ) external payable whenNotPaused nonReentrant {
        require(
            _owns(msg.sender, matronId),
            "Matron owner only"
        );

        require(
            _owns(address(siringAuction), sireId),
            "Sire not escrowed"
        );

        uint256 price = siringAuction.getCurrentPrice(sireId);

        uint256 requiredPayment = price + autoBirthFee;

        require(
            msg.value >= requiredPayment,
            "Insufficient payment"
        );

        // Complete breeding effects before sending ETH.
        _breedWith(matronId, sireId, msg.sender);

        _credit(msg.sender, msg.value - requiredPayment);

        // A failed auction call reverts the entire transaction.
        siringAuction.bid{value: price}(sireId);
    }

    function withdrawAuctionBalances()
        external
        onlyCLevel
        nonReentrant
    {
        saleAuction.withdrawBalance();
        siringAuction.withdrawBalance();
    }

    function withdrawERC20Balance(
        address erc20Address,
        address to
    ) external onlyCLevel nonReentrant {
        require(
            address(saleAuctionERC20) != address(0),
            "ERC20 auction unavailable"
        );

        require(to != address(0), "Invalid recipient");

        bool success = saleAuctionERC20.withdrawERC20Balance(
            erc20Address,
            to
        );

        require(success, "ERC20 withdrawal failed");
    }
}


// ============================================================
// Panda minting
// ============================================================

abstract contract PandaMinting is PandaAuction {
    uint256 public constant GEN0_CREATION_LIMIT = 45000;

    uint256 public constant GEN0_STARTING_PRICE = 0.1 ether;

    uint256 public constant GEN0_AUCTION_DURATION = 1 days;

    uint256 public constant OPEN_PACKAGE_PRICE = 0.01 ether;

    function createWizzPanda(
        uint256[2] calldata genes,
        uint256 generation,
        address pandaOwner
    ) external onlyCOO whenNotPaused nonReentrant {
        if (pandaOwner == address(0)) {
            pandaOwner = cooAddress;
        }

        _createPanda(
            0,
            0,
            generation,
            genes,
            pandaOwner
        );
    }

    function createPanda(
        uint256[2] calldata genes,
        uint256 generation,
        uint256 pandaType
    )
        external
        payable
        onlyCOO
        whenNotPaused
        nonReentrant
    {
        require(
            msg.value == OPEN_PACKAGE_PRICE,
            "Incorrect package fee"
        );

        require(pandaType <= 1, "Invalid panda type");

        uint256 kittenId = _createPanda(
            0,
            0,
            generation,
            genes,
            address(saleAuction)
        );

        saleAuction.createPanda(kittenId, pandaType);
    }

    function createGen0Auction(
        uint256 pandaId
    ) external onlyCOO whenNotPaused nonReentrant {
        require(_owns(msg.sender, pandaId), "Owner only");
        require(!isPregnant(pandaId), "Pregnant panda");

        uint256 startingPrice = _computeNextGen0Price();

        _approve(pandaId, address(saleAuction));

        saleAuction.createGen0Auction(
            pandaId,
            startingPrice,
            0,
            GEN0_AUCTION_DURATION,
            msg.sender
        );
    }

    function _computeNextGen0Price()
        internal
        view
        returns (uint256)
    {
        uint256 average = saleAuction.averageGen0SalePrice();

        uint256 nextPrice = average + average / 2;

        require(
            nextPrice <= type(uint128).max,
            "Auction price overflow"
        );

        return nextPrice < GEN0_STARTING_PRICE
            ? GEN0_STARTING_PRICE
            : nextPrice;
    }
}


// ============================================================
// Main contract
// ============================================================

contract PandaCore is PandaMinting {
    address public newContractAddress;

    constructor(
        address provider
    ) PandaBreeding(provider) {}

    function init()
        external
        onlyCEO
        whenPaused
        nonReentrant
    {
        require(pandas.length == 0, "Already initialized");

        wizzPandaQuota[1] = 100;

        // Reserve token ID zero without minting a transferable NFT.
        Panda storage sentinel = pandas.push();

        sentinel.genes[0] = type(uint256).max;
        sentinel.genes[1] = type(uint256).max;
        sentinel.birthTime = uint64(block.timestamp);
    }

    function setNewAddress(
        address newAddress
    ) external onlyCEO whenPaused {
        newContractAddress = newAddress;

        emit ContractUpgrade(newAddress);
    }

    receive() external payable {
        require(
            msg.sender == address(saleAuction) ||
            msg.sender == address(siringAuction) ||
            msg.sender == address(saleAuctionERC20),
            "Unauthorized ETH sender"
        );
    }

    function getPanda(
        uint256 id
    )
        external
        view
        returns (
            bool isGestating,
            bool isReady,
            uint256 cooldownIndex,
            uint256 nextActionAt,
            uint256 siringWithId,
            uint256 birthTime,
            uint256 matronId,
            uint256 sireId,
            uint256 generation,
            uint256[2] memory genes
        )
    {
        require(id < pandas.length, "Invalid panda ID");

        Panda storage panda = pandas[id];

        isGestating = panda.siringWithId != 0;
        isReady = panda.cooldownEndBlock <= block.number;
        cooldownIndex = panda.cooldownIndex;
        nextActionAt = panda.cooldownEndBlock;
        siringWithId = panda.siringWithId;
        birthTime = panda.birthTime;
        matronId = panda.matronId;
        sireId = panda.sireId;
        generation = panda.generation;
        genes = panda.genes;
    }

    function unpause()
        public
        override
        onlyCEO
        whenPaused
    {
        require(pandas.length > 0, "Not initialized");

        require(
            address(saleAuction) != address(0),
            "Missing sale auction"
        );

        require(
            address(siringAuction) != address(0),
            "Missing siring auction"
        );

        require(
            address(geneScience) != address(0),
            "Missing gene science"
        );

        require(
            newContractAddress == address(0),
            "Contract upgraded"
        );

        _unpause();
    }

    function withdrawBalance()
        external
        onlyCFO
        nonReentrant
    {
        uint256 reserved =
            reservedBirthFees + totalPendingPayments;

        uint256 balance = address(this).balance;

        require(balance > reserved, "No available balance");

        uint256 amount = balance - reserved;

        (bool success, ) = payable(cfoAddress).call{
            value: amount
        }("");

        require(success, "CFO withdrawal failed");
    }
}