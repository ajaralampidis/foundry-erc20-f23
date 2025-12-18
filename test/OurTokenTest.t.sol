// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {DeployOurToken} from "../script/DeployOurToken.s.sol";
import {OurToken} from "../src/OurToken.sol";
import {Test} from "forge-std/Test.sol";
import {StdCheats} from "forge-std/StdCheats.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

interface MintableToken {
    function mint(address, uint256) external;
}

contract OurTokenTest is StdCheats, Test {
    OurToken public ourToken;
    DeployOurToken public deployer;

    address public alice = makeAddr("alice");
    address public bob = makeAddr("bob");

    function setUp() public {
        deployer = new DeployOurToken();
        ourToken = deployer.run();
    }

    /*//////////////////////////////////////////////////////////////
                              BASICS
    //////////////////////////////////////////////////////////////*/

    function testInitialSupply() public {
        assertEq(ourToken.totalSupply(), deployer.INITIAL_SUPPLY());
    }

    function testDeployerGetsInitialSupply() public {
        assertEq(ourToken.balanceOf(msg.sender), deployer.INITIAL_SUPPLY());
    }

    function testTokenMetadata() public {
        assertEq(ourToken.name(), "OurToken");
        assertEq(ourToken.symbol(), "OT");
        assertEq(ourToken.decimals(), 18);
    }

    function testUsersCantMint() public {
        vm.expectRevert();
        MintableToken(address(ourToken)).mint(address(this), 1);
    }

    /*//////////////////////////////////////////////////////////////
                              TRANSFERS
    //////////////////////////////////////////////////////////////*/

    function testTransferWorks() public {
        uint256 amount = 100 ether;

        vm.prank(msg.sender);
        ourToken.transfer(alice, amount);

        assertEq(ourToken.balanceOf(alice), amount);
        assertEq(ourToken.balanceOf(msg.sender), deployer.INITIAL_SUPPLY() - amount);
    }

    function testTransferFailsIfInsufficientBalance() public {
        vm.expectRevert();
        ourToken.transfer(alice, 1);
    }

    function testTransferZeroAmount() public {
        uint256 deployerBalance = ourToken.balanceOf(msg.sender);

        vm.prank(msg.sender);
        ourToken.transfer(alice, 0);

        assertEq(ourToken.balanceOf(msg.sender), deployerBalance);
        assertEq(ourToken.balanceOf(alice), 0);
    }

    /*//////////////////////////////////////////////////////////////
                             ALLOWANCES
    //////////////////////////////////////////////////////////////*/

    function testApproveSetsAllowance() public {
        uint256 allowance = 50 ether;

        vm.prank(msg.sender);
        ourToken.approve(alice, allowance);

        assertEq(ourToken.allowance(msg.sender, alice), allowance);
    }

    function testTransferFromWorks() public {
        uint256 allowance = 100 ether;
        uint256 transferAmount = 40 ether;

        vm.startPrank(msg.sender);
        ourToken.approve(alice, allowance);
        vm.stopPrank();

        vm.prank(alice);
        ourToken.transferFrom(msg.sender, bob, transferAmount);

        assertEq(ourToken.balanceOf(bob), transferAmount);
        assertEq(ourToken.allowance(msg.sender, alice), allowance - transferAmount);
    }

    function testTransferFromFailsIfNotApproved() public {
        vm.prank(alice);
        vm.expectRevert();
        ourToken.transferFrom(msg.sender, bob, 1);
    }

    function testTransferFromFailsIfAllowanceTooLow() public {
        vm.prank(msg.sender);
        ourToken.approve(alice, 10);

        vm.prank(alice);
        vm.expectRevert();
        ourToken.transferFrom(msg.sender, bob, 20);
    }

    function testTransferFromFailsIfBalanceTooLow() public {
        uint256 amount = 100 ether;

        vm.prank(alice);
        ourToken.approve(msg.sender, amount);

        vm.prank(bob);
        vm.expectRevert();
        bool success = ourToken.transferFrom(alice, bob, amount);
        assertEq(success, false);
    }

    /*//////////////////////////////////////////////////////////////
                              EVENTS (OPTIONAL)
    //////////////////////////////////////////////////////////////*/

    function testTransferEmitsEvent() public {
        uint256 amount = 1 ether;

        vm.prank(msg.sender);
        vm.expectEmit(true, true, false, true);
        emit IERC20.Transfer(msg.sender, alice, amount);

        ourToken.transfer(alice, amount);
    }
}
