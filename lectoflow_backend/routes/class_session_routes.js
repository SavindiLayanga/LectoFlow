const express = require('express');
const router = express.Router();

const {
    getAllSessions,
    getSessionsByClass,
    getTodaySessions,
    addSession,
    updateSession,
    deleteSession
} = require('../controllers/class_session_controller');

// Get all sessions
router.get('/', getAllSessions);

// Get today's sessions
router.get('/today', getTodaySessions);

// Get sessions by class
router.get('/class/:classId', getSessionsByClass);

// Add new session
router.post('/', addSession);

// Update session
router.put('/:id', updateSession);

// Delete session
router.delete('/:id', deleteSession);

module.exports = router;
