// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title PersonalVault
/// @author
/// @notice Vault sederhana untuk menyimpan ETH hingga waktu tertentu.
/// @dev Hanya owner yang dapat melakukan deposit, withdraw, dan memperpanjang waktu lock.
contract PersonalVault {
    // ============================================================
    // STATE VARIABLES
    // ============================================================

    /// @notice Pemilik vault.
    address public owner;

    /// @notice Waktu ketika ETH dapat ditarik.
    uint256 public unlockTime;

    // ============================================================
    // EVENTS
    // ============================================================

    /// @notice Dicatat ketika owner melakukan deposit ETH.
    /// @param sender Alamat yang melakukan deposit.
    /// @param amount Jumlah ETH yang didepositkan.
    event Deposit(address indexed sender, uint256 amount);

    /// @notice Dicatat ketika owner berhasil menarik seluruh saldo.
    /// @param amount Jumlah ETH yang ditarik.
    /// @param timestamp Waktu penarikan.
    event Withdrawal(uint256 amount, uint256 timestamp);

    /// @notice Dicatat ketika unlock time diperpanjang.
    /// @param newUnlockTime Unlock time terbaru.
    event LockExtended(uint256 newUnlockTime);

    // ============================================================
    // CUSTOM ERRORS
    // ============================================================

    /// @notice Withdraw dilakukan sebelum unlock time.
    error FundsLocked();

    /// @notice Caller bukan owner.
    error NotOwner();

    /// @notice Unlock time baru tidak valid.
    error InvalidUnlockTime();

    /// @notice Vault tidak memiliki saldo.
    error NoFunds();

    /// @notice Transfer ETH gagal.
    error TransferFailed();

    // ============================================================
    // MODIFIERS
    // ============================================================

    /// @dev Membatasi agar hanya owner yang dapat memanggil fungsi.
    modifier onlyOwner() {
        if (msg.sender != owner) {
            revert NotOwner();
        }
        _;
    }

    // ============================================================
    // CONSTRUCTOR
    // ============================================================

    /// @notice Membuat vault baru.
    /// @param _unlockTime Timestamp ketika vault dapat di-withdraw.
    constructor(uint256 _unlockTime) payable {
        require(
            _unlockTime > block.timestamp,
            "Unlock time must be in the future"
        );

        owner = msg.sender;
        unlockTime = _unlockTime;
    }

    // ============================================================
    // FUNCTIONS
    // ============================================================

    /// @notice Menyimpan ETH ke dalam vault.
    /// @dev Hanya owner yang dapat melakukan deposit.
    function deposit() external payable onlyOwner {
        emit Deposit(msg.sender, msg.value);
    }

    /// @notice Menarik seluruh saldo vault setelah unlock time.
    function withdraw() external onlyOwner {
        // ========================================================
        // CHECKS
        // ========================================================

        // Pastikan waktu lock sudah berakhir.
        if (block.timestamp < unlockTime) {
            revert FundsLocked();
        }

        // Ambil seluruh saldo vault.
        uint256 amount = address(this).balance;

        // Pastikan vault memiliki saldo.
        if (amount == 0) {
            revert NoFunds();
        }

        // ========================================================
        // INTERACTION
        // ========================================================

        // Kirim seluruh ETH kepada owner menggunakan call().
        (bool success, ) = payable(owner).call{value: amount}("");

        if (!success) {
            revert TransferFailed();
        }

        // Catat event withdraw.
        emit Withdrawal(amount, block.timestamp);
    }

    /// @notice Memperpanjang waktu lock.
    /// @param newTime Timestamp unlock baru.
    function extendLock(uint256 newTime) external onlyOwner {
        // Unlock time hanya boleh diperpanjang.
        if (newTime <= unlockTime) {
            revert InvalidUnlockTime();
        }

        unlockTime = newTime;

        emit LockExtended(newTime);
    }

    /// @notice Mengembalikan saldo ETH yang tersimpan di vault.
    /// @return Saldo ETH contract.
    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }
}