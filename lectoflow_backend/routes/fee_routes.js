const express = require('express');
const router = express.Router();

const {
    getAllFees,
    generateFee,
    updateFeeStatus,
    getFeesByStudent
} = require('../controllers/fee_controller');

// get all fees
router.get('/', getAllFees);

// generate daily fee
router.post('/', generateFee);

// update fee payment status
router.put('/:id', updateFeeStatus);

// get fees by student
router.get('/student/:studentId', getFeesByStudent);

module.exports = router;