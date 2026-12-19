const express = require('express');
const router = express.Router();

const {
    getAllFees,
    generateFee,
    deleteFeeForSession,
    getFeesBySession,
    updateFeeStatus,
    getFeesByStudent
} = require('../controllers/fee_controller');

// get all fees
router.get('/', getAllFees);

// get fees by session
router.get('/class', getFeesBySession);

// generate / upsert daily fee
router.post('/', generateFee);

// remove fee for session (absent)
router.delete('/session', deleteFeeForSession);

// update fee payment status
router.put('/:id', updateFeeStatus);

// get fees by student
router.get('/student/:studentId', getFeesByStudent);

module.exports = router;
