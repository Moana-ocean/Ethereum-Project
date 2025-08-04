 // SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

/**
 * @title BloodDonationSystem
 * @dev 去中心化血液捐赠管理系统
 * 实现患者数据主权、透明化流程、可信协作和隐私保护
 */
contract BloodDonationSystem is AccessControl, Pausable, ReentrancyGuard {
    using Counters for Counters.Counter;
    
    // 角色定义
    bytes32 public constant PATIENT_ROLE = keccak256("PATIENT_ROLE");
    bytes32 public constant HOSPITAL_ROLE = keccak256("HOSPITAL_ROLE");
    bytes32 public constant BLOOD_BANK_ROLE = keccak256("BLOOD_BANK_ROLE");
    bytes32 public constant LAB_ROLE = keccak256("LAB_ROLE");
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    
    // 数据结构
    struct Patient {
        string patientId;
        string medicalHistoryHash; // IPFS上的加密医疗记录哈希
        string personalInfoHash;   // IPFS上的加密个人信息哈希
        bool isActive;
        uint256 registrationDate;
        mapping(address => bool) consentGiven;
        mapping(address => uint256) consentExpiry;
    }
    
    struct BloodDonation {
        string donationId;
        string patientId;
        string bloodType;
        uint256 donationDate;
        string testResultsHash;    // IPFS上的检测结果哈希
        DonationStatus status;
        string locationHash;       // 存储位置哈希
        uint256 expiryDate;
        string hospitalId;
        string labId;
    }
    
    struct Consent {
        address requester;
        uint256 timestamp;
        bool isActive;
        string purpose;
        uint256 expiryDate;
        string dataType; // "medical_history", "personal_info", "donation_records"
    }
    
    struct Hospital {
        string hospitalId;
        string name;
        string location;
        bool isActive;
        uint256 registrationDate;
    }
    
    enum DonationStatus { 
        DONATED, 
        TESTING, 
        APPROVED, 
        REJECTED, 
        STORED, 
        DISTRIBUTED, 
        EXPIRED 
    }
    
    // 状态变量
    Counters.Counter private _patientIds;
    Counters.Counter private _donationIds;
    Counters.Counter private _hospitalIds;
    
    mapping(string => Patient) public patients;
    mapping(string => BloodDonation) public donations;
    mapping(string => Hospital) public hospitals;
    mapping(string => Consent[]) public patientConsents;
    mapping(address => string) public addressToPatientId;
    
    // 事件
    event PatientRegistered(string patientId, string medicalHistoryHash, uint256 timestamp);
    event BloodDonationCreated(string donationId, string patientId, string bloodType, uint256 timestamp);
    event TestResultsUpdated(string donationId, string testResultsHash, DonationStatus status);
    event BloodDonationDistributed(string donationId, string hospitalId, uint256 timestamp);
    event ConsentGranted(string patientId, address requester, string purpose, string dataType, uint256 expiryDate);
    event ConsentRevoked(string patientId, address requester, uint256 timestamp);
    event HospitalRegistered(string hospitalId, string name, string location, uint256 timestamp);
    event MedicalRecordUpdated(string patientId, string newHash, uint256 timestamp);
    
    constructor() {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(ADMIN_ROLE, msg.sender);
    }
    
    /**
     * @dev 注册患者
     */
    function registerPatient(
        string memory _medicalHistoryHash,
        string memory _personalInfoHash
    ) 
        public 
        whenNotPaused 
        nonReentrant
        returns (string memory patientId) 
    {
        require(bytes(_medicalHistoryHash).length > 0, "Medical history hash required");
        require(bytes(_personalInfoHash).length > 0, "Personal info hash required");
        
        _patientIds.increment();
        patientId = string(abi.encodePacked("PATIENT_", _patientIds.current()));
        
        Patient storage patient = patients[patientId];
        patient.patientId = patientId;
        patient.medicalHistoryHash = _medicalHistoryHash;
        patient.personalInfoHash = _personalInfoHash;
        patient.isActive = true;
        patient.registrationDate = block.timestamp;
        
        addressToPatientId[msg.sender] = patientId;
        _grantRole(PATIENT_ROLE, msg.sender);
        
        emit PatientRegistered(patientId, _medicalHistoryHash, block.timestamp);
    }
    
    /**
     * @dev 注册医院
     */
    function registerHospital(
        string memory _name,
        string memory _location
    ) 
        public 
        onlyRole(ADMIN_ROLE) 
        whenNotPaused 
        returns (string memory hospitalId) 
    {
        _hospitalIds.increment();
        hospitalId = string(abi.encodePacked("HOSPITAL_", _hospitalIds.current()));
        
        Hospital storage hospital = hospitals[hospitalId];
        hospital.hospitalId = hospitalId;
        hospital.name = _name;
        hospital.location = _location;
        hospital.isActive = true;
        hospital.registrationDate = block.timestamp;
        
        emit HospitalRegistered(hospitalId, _name, _location, block.timestamp);
    }
    
    /**
     * @dev 创建血液捐赠记录
     */
    function createBloodDonation(
        string memory _patientId,
        string memory _bloodType
    ) 
        public 
        onlyRole(HOSPITAL_ROLE) 
        whenNotPaused 
        nonReentrant
        returns (string memory donationId) 
    {
        require(patients[_patientId].isActive, "Patient not active");
        require(bytes(_bloodType).length > 0, "Blood type required");
        
        _donationIds.increment();
        donationId = string(abi.encodePacked("DONATION_", _donationIds.current()));
        
        BloodDonation storage donation = donations[donationId];
        donation.donationId = donationId;
        donation.patientId = _patientId;
        donation.bloodType = _bloodType;
        donation.donationDate = block.timestamp;
        donation.status = DonationStatus.DONATED;
        donation.expiryDate = block.timestamp + 42 days; // 血液有效期42天
        donation.hospitalId = "HOSPITAL_1"; // 简化处理
        
        emit BloodDonationCreated(donationId, _patientId, _bloodType, block.timestamp);
    }
    
    /**
     * @dev 更新检测结果
     */
    function updateTestResults(
        string memory _donationId,
        string memory _testResultsHash,
        DonationStatus _status
    ) 
        public 
        onlyRole(LAB_ROLE) 
        whenNotPaused 
    {
        require(donations[_donationId].donationDate > 0, "Donation not found");
        
        BloodDonation storage donation = donations[_donationId];
        donation.testResultsHash = _testResultsHash;
        donation.status = _status;
        donation.labId = "LAB_1"; // 简化处理
        
        emit TestResultsUpdated(_donationId, _testResultsHash, _status);
    }
    
    /**
     * @dev 分发血液
     */
    function distributeBlood(
        string memory _donationId,
        string memory _targetHospitalId
    ) 
        public 
        onlyRole(BLOOD_BANK_ROLE) 
        whenNotPaused 
        nonReentrant
    {
        BloodDonation storage donation = donations[_donationId];
        require(donation.status == DonationStatus.APPROVED, "Donation not approved");
        require(donation.expiryDate > block.timestamp, "Donation expired");
        
        donation.status = DonationStatus.DISTRIBUTED;
        
        emit BloodDonationDistributed(_donationId, _targetHospitalId, block.timestamp);
    }
    
    /**
     * @dev 授予数据访问同意
     */
    function grantConsent(
        string memory _patientId,
        address _requester,
        string memory _purpose,
        string memory _dataType,
        uint256 _expiryDate
    ) 
        public 
        whenNotPaused 
        nonReentrant
    {
        require(patients[_patientId].isActive, "Patient not active");
        require(_expiryDate > block.timestamp, "Invalid expiry date");
        require(bytes(_dataType).length > 0, "Data type required");
        
        Consent memory newConsent = Consent({
            requester: _requester,
            timestamp: block.timestamp,
            isActive: true,
            purpose: _purpose,
            expiryDate: _expiryDate,
            dataType: _dataType
        });
        
        patientConsents[_patientId].push(newConsent);
        patients[_patientId].consentGiven[_requester] = true;
        patients[_patientId].consentExpiry[_requester] = _expiryDate;
        
        emit ConsentGranted(_patientId, _requester, _purpose, _dataType, _expiryDate);
    }
    
    /**
     * @dev 撤销数据访问同意
     */
    function revokeConsent(string memory _patientId, address _requester) 
        public 
        whenNotPaused 
        nonReentrant
    {
        require(patients[_patientId].isActive, "Patient not active");
        
        patients[_patientId].consentGiven[_requester] = false;
        patients[_patientId].consentExpiry[_requester] = 0;
        
        // 标记同意为无效
        for (uint i = 0; i < patientConsents[_patientId].length; i++) {
            if (patientConsents[_patientId][i].requester == _requester) {
                patientConsents[_patientId][i].isActive = false;
                break;
            }
        }
        
        emit ConsentRevoked(_patientId, _requester, block.timestamp);
    }
    
    /**
     * @dev 更新医疗记录
     */
    function updateMedicalRecord(
        string memory _patientId,
        string memory _newMedicalHistoryHash
    ) 
        public 
        whenNotPaused 
        nonReentrant
    {
        require(patients[_patientId].isActive, "Patient not active");
        require(bytes(_newMedicalHistoryHash).length > 0, "New hash required");
        
        patients[_patientId].medicalHistoryHash = _newMedicalHistoryHash;
        
        emit MedicalRecordUpdated(_patientId, _newMedicalHistoryHash, block.timestamp);
    }
    
    /**
     * @dev 检查是否有数据访问权限
     */
    function hasConsent(
        string memory _patientId, 
        address _requester,
        string memory _dataType
    ) 
        public 
        view 
        returns (bool) 
    {
        if (!patients[_patientId].isActive) return false;
        
        // 检查是否有有效的同意
        for (uint i = 0; i < patientConsents[_patientId].length; i++) {
            Consent memory consent = patientConsents[_patientId][i];
            if (consent.requester == _requester && 
                consent.isActive && 
                consent.expiryDate > block.timestamp &&
                keccak256(bytes(consent.dataType)) == keccak256(bytes(_dataType))) {
                return true;
            }
        }
        
        return false;
    }
    
    /**
     * @dev 获取患者信息
     */
    function getPatientInfo(string memory _patientId) 
        public 
        view 
        returns (
            string memory patientId,
            string memory medicalHistoryHash,
            string memory personalInfoHash,
            bool isActive,
            uint256 registrationDate
        ) 
    {
        Patient storage patient = patients[_patientId];
        return (
            patient.patientId,
            patient.medicalHistoryHash,
            patient.personalInfoHash,
            patient.isActive,
            patient.registrationDate
        );
    }
    
    /**
     * @dev 获取捐赠信息
     */
    function getDonationInfo(string memory _donationId) 
        public 
        view 
        returns (
            string memory donationId,
            string memory patientId,
            string memory bloodType,
            uint256 donationDate,
            string memory testResultsHash,
            DonationStatus status,
            uint256 expiryDate
        ) 
    {
        BloodDonation storage donation = donations[_donationId];
        return (
            donation.donationId,
            donation.patientId,
            donation.bloodType,
            donation.donationDate,
            donation.testResultsHash,
            donation.status,
            donation.expiryDate
        );
    }
    
    /**
     * @dev 暂停合约
     */
    function pause() public onlyRole(ADMIN_ROLE) {
        _pause();
    }
    
    /**
     * @dev 恢复合约
     */
    function unpause() public onlyRole(ADMIN_ROLE) {
        _unpause();
    }
}